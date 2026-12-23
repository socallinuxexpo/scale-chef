# Move an existing user, and the group of the same name, to the IDs we have for
# them in libraries/users.rb.
#
# fb_users will happily change IDs, but usermod refuses to do so for a user with
# running processes, and nothing re-owns the user's files. So, this needs to run
# before fb_users. It does nothing if the user isn't there, or is already right.

unified_mode true

property :user, String, :name_property => true
# Anything which may be running as the user. They're stopped while we work, and
# those which were running are started again.
property :services, Array, :default => []

default_action :run

action_class do
  def current_ids
    [
      ::Etc.getpwnam(new_resource.user).uid,
      ::Etc.getgrnam(new_resource.user).gid,
    ]
  rescue ArgumentError
    nil
  end
end

action :run do
  user = new_resource.user
  old = current_ids
  new = [
    FB::Users::UID_MAP[user]['uid'],
    FB::Users::GID_MAP[user]['gid'],
  ]

  bash "renumber #{user} to #{new.join(':')}" do
    not_if { old.nil? || old == new }
    environment(
      'USERNAME' => user,
      'SERVICES' => new_resource.services.join(' '),
      'OLD_UID' => old&.first.to_s,
      'OLD_GID' => old&.last.to_s,
      'NEW_UID' => new.first.to_s,
      'NEW_GID' => new.last.to_s,
      # usermod won't change this on a running user either
      'NEW_HOME' => node.dig('fb_users', 'users', user, 'home').to_s,
    )
    code <<~'EOH'
      set -euo pipefail

      owner=$(getent passwd "$NEW_UID" | cut -d: -f1 || true)
      group=$(getent group "$NEW_GID" | cut -d: -f1 || true)
      if [ "${owner:-$USERNAME}" != "$USERNAME" ] ||
         [ "${group:-$USERNAME}" != "$USERNAME" ]; then
        echo "$NEW_UID:$NEW_GID is already in use: '$owner':'$group'" >&2
        exit 1
      fi

      tmp=$(mktemp -d)
      touch "$tmp/modes" "$tmp/caps"
      active=()
      # Always put everything back, even if we fail part way through
      finish() {
        while IFS= read -r -d '' line; do
          chmod "${line%% *}" "${line#* }" || true
        done < "$tmp/modes"
        while IFS= read -r line; do
          file=${line% *}
          setcap "${line##* }" "${file% =}" || true
        done < "$tmp/caps"
        for svc in $SERVICES; do
          systemctl unmask --runtime --quiet "$svc" || true
        done
        if [ "${#active[@]}" -gt 0 ]; then
          systemctl start "${active[@]}"
        fi
        rm -rf "$tmp"
      }
      trap finish EXIT

      for svc in $SERVICES; do
        case "$(systemctl show -P ActiveState "$svc")" in
          active|activating|reloading) active+=("$svc") ;;
        esac
      done
      if [ "${#active[@]}" -gt 0 ]; then
        systemctl stop "${active[@]}"
      fi
      # Make sure socket or dbus activation can't bring them back
      for svc in $SERVICES; do
        systemctl mask --runtime --quiet "$svc" || true
      done
      if pgrep -l -u "$OLD_UID" >&2; then
        echo "$USERNAME still has processes running, not renumbering" >&2
        exit 1
      fi

      # All local filesystems, but not what's inside of containers, which have
      # their own idea of who has these IDs.
      findmnt -rno FSTYPE,TARGET | awk '
        $1 ~ /^(ext4|xfs|btrfs|tmpfs)$/ && $2 != "/" &&
          $2 !~ /^\/(var\/lib|run)\/(containers|docker)(\/|$)/ { print $2 }
      ' > "$tmp/mounts"
      mapfile -t mounts < "$tmp/mounts"
      # Some mounts come and go, like /run/user/$UID when someone logs out, so
      # it's only an error if the mount is still there.
      files() {
        for mount in / "${mounts[@]}"; do
          find "$mount" -xdev -ignore_readdir_race \
            \( -path /var/lib/containers -o -path /var/lib/docker \) -prune \
            -o "$@" || [ ! -e "$mount" ]
        done
      }

      # chown drops setuid, setgid, and capabilities, so save them for finish()
      files -type f \( -uid "$OLD_UID" -o -gid "$OLD_GID" \) -perm /7000 \
        -printf '%m %p\0' > "$tmp/modes"
      files -type f \( -uid "$OLD_UID" -o -gid "$OLD_GID" \) -perm /111 \
        -print0 | xargs -0r getcap > "$tmp/caps"

      # By number, and before changing the IDs, so that if we die part way
      # through, the next run will pick up where we left off.
      files -uid "$OLD_UID" -print0 | xargs -0r chown -h "$NEW_UID"
      files -gid "$OLD_GID" -print0 | xargs -0r chgrp -h "$NEW_GID"

      if [ "$OLD_GID" != "$NEW_GID" ]; then
        groupmod -g "$NEW_GID" "$USERNAME"
      fi
      usermod -u "$NEW_UID" -g "$NEW_GID" ${NEW_HOME:+-d "$NEW_HOME"} "$USERNAME"

      # dbus looks up the users in its policies when it loads them, so until it
      # does that again it won't let the user own any names (e.g. polkitd)
      if systemctl is-active --quiet dbus.service; then
        systemctl reload dbus.service
      fi
    EOH
  end
end
