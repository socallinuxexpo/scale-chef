# Public keys live in the fb_ssh_authorized_keys data bag, one item
# per user, and are written to /etc/ssh/authorized_keys/<user>.
node.default['fb_ssh']['enable_central_authorized_keys'] = true

# Our sshd_config sets its own algorithms. Including sshd_config.d would
# put the distro's drop-ins (and with them crypto-policies) first, and
# since sshd uses the first value it sees, they'd override ours.
node.default['fb_ssh']['support_config_d'] = false
# ... but that same flag also controls ssh_config, so put back the
# distro's client config, which is just this Include
node.default['fb_ssh']['ssh_config'] = {
  'Include' => '/etc/ssh/ssh_config.d/*.conf',
}

# fb_ssh sets this, but we never have, so keep sshd's default
node.rm('fb_ssh', 'sshd_config', 'PermitRootLogin')

# CentOS will likely backport mldsa support, so lets automatically
# pick it up
mldsa_ok = ::File.exist?('/usr/bin/ssh') && shell_out(
  'ssh', '-Q', 'key'
).stdout.split.include?('ssh-mldsa44-ed25519')

key_algos = [
  # PQ
  'ssh-mldsa44-ed25519',
  # non-PQ, fallback for now, until we know all clients are
  # updated
  'rsa-sha2-512',
]

if mldsa_ok
  mldsa_path = '/etc/ssh/ssh_host_mldsa44_ed25519_key'
  execute 'generate mldsa44-ed25519 host key' do
    command "ssh-keygen -q -t mldsa44-ed25519 -N '' -f #{mldsa_path}"
    creates mldsa_path
    notifies :restart, 'service[ssh]'
  end
else
  # drop 'ssh-mldsa44-ed25519' from the list : (
  key_algos.shift
end

{
  'GSSAPIAuthentication' => false,
  'GSSAPICleanupCredentials' => false,
  'KexAlgorithms' => [
    # preferred PQ
    'mlkem768x25519-sha256',
    # PQ, supported since OpenSSH 8.5 in 2021
    'sntrup761x25519-sha512',
  ].join(','),
  'HostKeyAlgorithms' => key_algos.join(','),
  'Ciphers' => [
    'aes256-gcm@openssh.com',
    'aes128-gcm@openssh.com',
  ].join(','),
  # require modern MACs - though with GCM algos, these never get
  # negotiated, so this is really a just-in-case thing
  'MACs' => [
    'hmac-sha2-256-etm@openssh.com',
    'hmac-sha2-512-etm@openssh.com',
    'hmac-sha2-256',
    'hmac-sha2-512',
  ].join(','),
  'PubkeyAcceptedAlgorithms' => key_algos.join(','),
  'RequiredRSASize' => 4096,
  'PasswordAuthentication' => false,
  'SyslogFacility' => 'AUTHPRIV',
  'UseDNS' => false,
  'X11Forwarding' => true,
}.each do |k, v|
  node.default['fb_ssh']['sshd_config'][k] = v
end

# CentOS will likely backport mldsa support, so lets automatically
# pick it up
mldsa_ok = ::File.exist?('/usr/bin/ssh') && shell_out(
  'ssh', '-Q', 'key'
).stdout.split.include?('ssh-mldsa44-ed25519')

if mldsa_ok
  mldsa_path = '/etc/ssh/ssh_host_mldsa44_ed25519_key'
  execute 'generate mldsa44-ed25519 host key' do
    command "ssh-keygen -q -t mldsa44-ed25519 -N '' -f #{mldsa_path}"
    creates mldsa_path
    notifies :restart, 'service[ssh]'
  end
else
  # drop 'ssh-mldsa44-ed25519' from the list : (
  node.default['fb_ssh']['sshd_config']['HostKeyAlgorithms'] = 'rsa-sha2-512'
  node.default['fb_ssh']['sshd_config']['PubkeyAcceptedAlgorithms'] =
    'rsa-sha2-512'
end

# ensure RSA key is at least 4K
rsa_path = '/etc/ssh/ssh_host_rsa_key'
execute 'SSH: ensure RSA host key is 4k+' do
  only_if { ::File.exist?('/usr/bin/ssh-keygen') }
  only_if do
    s = Mixlib::ShellOut.new("ssh-keygen -lf #{rsa_path}.pub")
    s.run_command
    size = s.stdout.split.first.to_i
    size < 4096
  end
  command "
    rm -f #{rsa_path} #{rsa_path}.pub
    ssh-keygen -q -t rsa -b 4096 -N '' -f #{rsa_path}
  "
  notifies :restart, 'service[ssh]'
end

# If we're on vagrant, keep vagrant's own key working
vagrant_keys = '/home/vagrant/.ssh/authorized_keys'
if ::File.exist?(vagrant_keys)
  ::File.readlines(vagrant_keys).map(&:strip).reject do |line|
    line.empty? || line.start_with?('#')
  end.each_with_index do |key, i|
    node.default['fb_ssh']['authorized_keys']['vagrant']["vagrant#{i}"] = key
  end
end
