# Which users and groups to set up. UIDs and GIDs are in libraries/users.rb,
# and SSH public keys are in data_bags/fb_ssh_authorized_keys/<user>.json

admins = %w{
  dcavalca
  phil
  bwann
  ilan
  bala
  jhoblitt
  ron
  leiz
  btmash
  drupalphil
  rothgar
  cbsmith
  karen
  celeste
  kcb
}

# We rely on the defaults in fb_users for everything else: a primary group of
# 'users', a shell of /bin/bash, and a managed homedir of /home/$USER
admins.each do |user|
  node.default['fb_users']['users'][user] = { 'action' => :add }
end

# System accounts which are the same on all hosts, but only those which don't
# belong to a service we have a cookbook for. Users for a service go in the
# cookbook for that service (see fb_apache, for example).
#
# The primary group is the username, and the shell is nologin, unless specified.
# The path to nologin matches what the OS packages use: for most of these that
# changed in EL10, but some have always used /usr/sbin.
nologin = node.centos_max_version?(9) ? '/sbin/nologin' : '/usr/sbin/nologin'
{
  'root' => { 'home' => '/root', 'shell' => '/bin/bash' },
  'bin' => { 'home' => '/bin' },
  'daemon' => { 'home' => '/sbin' },
  'adm' => { 'home' => '/var/adm' },
  'lp' => { 'home' => '/var/spool/lpd' },
  'sync' => { 'gid' => 'root', 'home' => '/sbin', 'shell' => '/bin/sync' },
  'shutdown' => {
    'gid' => 'root', 'home' => '/sbin', 'shell' => '/sbin/shutdown'
  },
  'halt' => { 'gid' => 'root', 'home' => '/sbin', 'shell' => '/sbin/halt' },
  'mail' => { 'home' => '/var/spool/mail' },
  'operator' => { 'gid' => 'root', 'home' => '/root' },
  'games' => { 'gid' => 'users', 'home' => '/usr/games' },
  'ftp' => { 'home' => '/var/ftp' },
  'tss' => { 'home' => '/', 'shell' => '/usr/sbin/nologin' },
  'tcpdump' => { 'home' => '/' },
  'dbus' => { 'home' => '/', 'shell' => '/usr/sbin/nologin' },
  'nobody' => { 'home' => '/' },
}.each do |user, info|
  node.default['fb_users']['users'][user] = {
    'gid' => user,
    'shell' => nologin,
    # These are things like / and /sbin, or belong to a package. If we manage
    # them, fb_users will chown them.
    'manage_home' => false,
    'action' => :add,
  }.merge(info)
end

# NOTE: fb_users makes membership match exactly what is here, so a group with
# no members will be emptied.
groups = {
  'sudo' => admins,
  'users' => [],
}

# cloud-init makes this user, but on vagrant 1000 is the vagrant user
unless node.vagrant?
  node.default['fb_users']['users']['ec2-user'] = {
    'gid' => 'ec2-user',
    'action' => :add,
  }
  groups['ec2-user'] = []
  groups['adm'] = ['ec2-user']
end

# comes with the EL10 images
unless node.centos_max_version?(9)
  node.default['fb_users']['users']['dhcpcd'] = {
    'gid' => 'dhcpcd',
    'home' => '/var/lib/dhcpcd',
    # owned by the package
    'manage_home' => false,
    'shell' => '/usr/sbin/nologin',
    'action' => :add,
  }

  groups['dhcpcd'] = []
  node.default['fb_users']['users']['systemd-oom'] = {
    'gid' => 'systemd-oom',
    'home' => '/',
    'manage_home' => false,
    'shell' => '/sbin/nologin',
    'action' => :add,
  }
  groups['systemd-oom'] = []
end

%w{
  root
  bin
  daemon
  sys
  tty
  disk
  lp
  mem
  kmem
  wheel
  cdrom
  mail
  man
  dialout
  floppy
  games
  utmp
  tape
  utempter
  kvm
  video
  ftp
  lock
  tss
  audio
  tcpdump
  dbus
  nobody
}.each do |group|
  groups[group] = []
end

groups.each do |group, members|
  node.default['fb_users']['groups'][group] = {
    'members' => members,
    'action' => :add,
  }
end

# These had different IDs on different hosts. Each can go away once all hosts
# have been converted.
fb_init_renumber_user 'chrony' do
  services %w{chronyd}
end

fb_init_renumber_user 'dd-agent' do
  services %w{datadog-agent datadog-agent-trace datadog-agent-process}
end

fb_init_renumber_user 'dhcpcd' do
  services %w{dhcpcd}
end

fb_init_renumber_user 'nginx' do
  services %w{nginx}
end

fb_init_renumber_user 'systemd-coredump'

node.default['fb_sudo']['users']['%sudo']['admins can run anything'] =
  'ALL=NOPASSWD: ALL'

node.default['fb_sudo']['users']['root']['avoid errors when root sudos'] =
  'ALL=NOPASSWD: ALL'
