#
# Cookbook Name:: scale_ssh
# Recipe:: default
#
# Copyright 2016, Southern California Linux Expo
#
# All rights reserved - Do Not Redistribute
#

package %w{openssh openssh-server openssh-clients} do
  action :upgrade
  notifies :restart, 'service[sshd]'
end

directory '/etc/ssh/authorized_keys' do
  owner 'root'
  group 'root'
  mode '0755'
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
  end
else
  # drop 'ssh-mldsa44-ed25519' from the list : (
  node.default['scale_ssh']['sshd_config']['HostKeyAlgorithms'] = 'rsa-sha2-512'
end

# ensure RSA key is at least 4K
rsa_path = '/etc/ssh/ssh_host_rsa_key'
execute 'SSH: ensure RSA host key is 4k+' do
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
  notifies :restart, 'service[sshd]'
end

scale_ssh_keys 'setup keys'

# If we're on vagrant, we need to copy the key to the new location
file '/etc/ssh/authorized_keys/vagrant' do
  only_if { ::File.exist?('/home/vagrant/.ssh/authorized_keys') }
  content lazy { File.read('/home/vagrant/.ssh/authorized_keys') }
  owner 'root'
  group 'root'
  mode '0644'
  action :create_if_missing
end

template '/etc/ssh/sshd_config' do
  source 'sshd_config.erb'
  owner 'root'
  group 'root'
  mode '0644'
  if Dir.glob('/etc/ssh/ssh_host_*_key').any?
    verify '/usr/sbin/sshd -t -f %{path}'
  end
  notifies :restart, 'service[sshd]'
end

service 'sshd' do
  action [:enable, :start]
end
