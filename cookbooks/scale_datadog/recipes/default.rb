# vim: syntax=ruby:expandtab:shiftwidth=2:softtabstop=2:tabstop=2
#
# Cookbook Name:: scale_datadog
# Recipe:: default
#

return if kitchen?

FB::Users.initialize_group(node, 'dd-agent')
node.default['fb_users']['users']['dd-agent'] = {
  'gid' => 'dd-agent',
  'home' => '/opt/datadog-agent',
  # owned by the package
  'manage_home' => false,
  'shell' => '/usr/sbin/nologin',
  'action' => :add,
}
# so it can collect logs from the journal
FB::Users.initialize_group(node, 'systemd-journal')
node.default['fb_users']['groups']['systemd-journal']['members'] +=
  ['dd-agent']

cookbook_file '/etc/pki/rpm-gpg/DATADOG_RPM_KEY.public' do
  source 'DATADOG_RPM_KEY.public'
  owner 'root'
  group 'root'
  mode '0644'
end

cookbook_file '/etc/yum.repos.d/datadog.repo' do
  source 'datadog.repo'
  owner 'root'
  group 'root'
  mode '0644'
end

package 'datadog-agent' do
  action :upgrade
  notifies :restart, 'service[datadog-agent]'
end

directory '/etc/datadog-agent' do
  owner 'dd-agent'
  group 'dd-agent'
  mode '0755'
end

template '/etc/datadog-agent/datadog.yaml' do
  source 'datadog.yaml.erb'
  owner 'dd-agent'
  group 'dd-agent'
  mode '0640'
  notifies :restart, 'service[datadog-agent]'
end

directory '/etc/datadog-agent/conf.d' do
  owner 'dd-agent'
  group 'dd-agent'
  mode '0755'
end

scale_datadog_monitor_configs 'update monitor configs' do
  notifies :restart, 'service[datadog-agent]'
end

service 'datadog-agent' do
  # the normal ruby-stile exist-and-not-nil check makes Chef warn because a
  # string is returned inside of it, and it thinks you are trying to use a
  # shell-command-style only_if
  not_if { node['scale_datadog']['config']['api_key'].nil? }
  action [:enable, :start]
end
