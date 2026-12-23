# UIDs and GIDs for fb_users. Being in these maps does *not* put a user or
# group on a machine, see recipes/user_settings.rb for that.
#
# These are in use on existing hosts: never change or re-use one, even after
# someone leaves. Keep these sorted by ID.
#
# System accounts which the OS packages have a fixed ID for use that. For those
# which don't, use 120-132: they aren't assigned to anything in the uidgid file
# in the 'setup' package, and useradd only hands out 201 and up on its own.
module FB
  class Users
    UID_MAP = {
      'root' => { 'uid' => 0, 'system' => true },
      'bin' => { 'uid' => 1, 'system' => true },
      'daemon' => { 'uid' => 2, 'system' => true },
      'adm' => { 'uid' => 3, 'system' => true },
      'lp' => { 'uid' => 4, 'system' => true },
      'sync' => { 'uid' => 5, 'system' => true },
      'shutdown' => { 'uid' => 6, 'system' => true },
      'halt' => { 'uid' => 7, 'system' => true },
      'mail' => { 'uid' => 8, 'system' => true },
      'operator' => { 'uid' => 11, 'system' => true },
      'games' => { 'uid' => 12, 'system' => true },
      'ftp' => { 'uid' => 14, 'system' => true },
      'mailman' => { 'uid' => 41, 'system' => true },
      'apache' => { 'uid' => 48, 'system' => true },
      'tss' => { 'uid' => 59, 'system' => true },
      'tcpdump' => { 'uid' => 72, 'system' => true },
      'sshd' => { 'uid' => 74, 'system' => true },
      'dbus' => { 'uid' => 81, 'system' => true },
      'postfix' => { 'uid' => 89, 'system' => true },
      'chrony' => { 'uid' => 120, 'system' => true },
      'dd-agent' => { 'uid' => 121, 'system' => true },
      'dhcpcd' => { 'uid' => 122, 'system' => true },
      'nginx' => { 'uid' => 123, 'system' => true },
      'systemd-coredump' => { 'uid' => 125, 'system' => true },
      'systemd-network' => { 'uid' => 192, 'system' => true },
      'uwsgi' => { 'uid' => 990, 'system' => true },
      # created by cloud-init
      'ec2-user' => { 'uid' => 1000 },
      # people, and drupaldeploy
      'dcavalca' => { 'uid' => 1001 },
      'phil' => { 'uid' => 1002 },
      'bwann' => { 'uid' => 1003 },
      'ilan' => { 'uid' => 1004 },
      'bala' => { 'uid' => 1005 },
      'jhoblitt' => { 'uid' => 1006 },
      'ron' => { 'uid' => 1007 },
      'leiz' => { 'uid' => 1008 },
      'btmash' => { 'uid' => 1009 },
      'drupalphil' => { 'uid' => 1010 },
      'rothgar' => { 'uid' => 1011 },
      'cbsmith' => { 'uid' => 1012 },
      'karen' => { 'uid' => 1013 },
      'celeste' => { 'uid' => 1014 },
      'kcb' => { 'uid' => 1015 },
      'drupaldeploy' => { 'uid' => 1016 },
      'nobody' => { 'uid' => 65534, 'system' => true },
    }.freeze

    GID_MAP = {
      'root' => { 'gid' => 0, 'system' => true },
      'bin' => { 'gid' => 1, 'system' => true },
      'daemon' => { 'gid' => 2, 'system' => true },
      'sys' => { 'gid' => 3, 'system' => true },
      'adm' => { 'gid' => 4, 'system' => true },
      'tty' => { 'gid' => 5, 'system' => true },
      'disk' => { 'gid' => 6, 'system' => true },
      'lp' => { 'gid' => 7, 'system' => true },
      'mem' => { 'gid' => 8, 'system' => true },
      'kmem' => { 'gid' => 9, 'system' => true },
      'wheel' => { 'gid' => 10, 'system' => true },
      'cdrom' => { 'gid' => 11, 'system' => true },
      'mail' => { 'gid' => 12, 'system' => true },
      'man' => { 'gid' => 15, 'system' => true },
      'dialout' => { 'gid' => 18, 'system' => true },
      'floppy' => { 'gid' => 19, 'system' => true },
      'games' => { 'gid' => 20, 'system' => true },
      'utmp' => { 'gid' => 22, 'system' => true },
      'tape' => { 'gid' => 33, 'system' => true },
      'utempter' => { 'gid' => 35, 'system' => true },
      'kvm' => { 'gid' => 36, 'system' => true },
      'video' => { 'gid' => 39, 'system' => true },
      'mailman' => { 'gid' => 41, 'system' => true },
      'apache' => { 'gid' => 48, 'system' => true },
      'ftp' => { 'gid' => 50, 'system' => true },
      'lock' => { 'gid' => 54, 'system' => true },
      'tss' => { 'gid' => 59, 'system' => true },
      'audio' => { 'gid' => 63, 'system' => true },
      'tcpdump' => { 'gid' => 72, 'system' => true },
      'sshd' => { 'gid' => 74, 'system' => true },
      'dbus' => { 'gid' => 81, 'system' => true },
      'postfix' => { 'gid' => 89, 'system' => true },
      'postdrop' => { 'gid' => 90, 'system' => true },
      'users' => { 'gid' => 100, 'system' => true },
      'chrony' => { 'gid' => 120, 'system' => true },
      'dd-agent' => { 'gid' => 121, 'system' => true },
      'dhcpcd' => { 'gid' => 122, 'system' => true },
      'nginx' => { 'gid' => 123, 'system' => true },
      'systemd-coredump' => { 'gid' => 125, 'system' => true },
      'systemd-network' => { 'gid' => 192, 'system' => true },
      'uwsgi' => { 'gid' => 987, 'system' => true },
      # created by cloud-init
      'ec2-user' => { 'gid' => 1000 },
      'sudo' => { 'gid' => 1001, 'system' => true },
      'nobody' => { 'gid' => 65534, 'system' => true },
    }.freeze
  end
end
