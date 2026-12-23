# This is where you set your own stuff...

# protect secret files
include_recipe 'pd_lsecrets'

node.default['scale_chef_client']['cookbook_dirs'] = [
  '/var/chef/repo/cookbooks',
]
node.default['scale_chef_client']['role_dir'] =
  '/var/chef/repo/roles'
node.default['scale_chef_client']['data_bag_dir'] =
  '/var/chef/repo/data_bags'

if node.vagrant?
  node.default['fb_sudo']['users']['vagrant'] = {
    'vagrant has full access on dev VMs' => 'ALL=NOPASSWD: ALL',
  }
end

%w{
  application_key
  api_key
}.each do |key|
  skey = "datadog_#{key}"
  if node['pd_lsecrets'][skey]
    node.default['scale_datadog']['config'][key] = node['pd_lsecrets'][skey]
  end
end

include_recipe '::postfix_settings'
include_recipe '::crypto_policies'
include_recipe '::ssh_settings'
include_recipe '::user_settings'

pkgs = %w{
  postfix-perl-scripts
  cyrus-sasl-plain
  cyrus-sasl-md5
  openssl
  ca-certificates
  tcpdump
}

if node.el_max_version?(8)
  pkgs << 'atop'
end

package pkgs do
  action :upgrade
end

queues = ['incoming', 'active', 'deferred']
node.default['scale_datadog']['monitors']['postfix'] = {
  'init_config' => nil,
  'instances' => [{
    'directory' => '/var/spool/postfix',
    'queues' => queues,
  }],
}
node.default['scale_datadog']['monitors']['journald']['logs'] = [
  {
    'type' => 'journald',
    'source' => 'journald',
    'service' => 'infra',
  },
]

group 'systemd-journal' do
  not_if { node.dig('etc', 'passwd', 'dd-agent').nil? }
  append true
  members ['dd-agent']
end

queues.each do |q|
  # the docs say they use /usr/bin/find, but they seem to use /bin/find
  # so just allow for both...
  node.default['fb_sudo']['users']['dd-agent']["postfix_#{q}"] =
    "ALL=(ALL) NOPASSWD:/usr/bin/find /var/spool/postfix/#{q} -type f," +
    "/bin/find /var/spool/postfix/#{q} -type f"
end

# NOTE: this is technically the default, but because we end up
# doing DHCPV6, network-scripts turns it back off. Which is dumb
# and what we really want is to set `IPV6_SET_SYCTL=no` in
# the ifcfg files, but not sure how to get cloud-init to do that
# so in the meantime we work around it with this
node.default['fb_sysctl']['net.ipv6.conf.all.accept_ra'] = 1
node.default['fb_sysctl']['net.ipv6.conf.default.accept_ra'] = 1
node.default['fb_sysctl'][
  "net.ipv6.conf.#{node['network']['default_interface']}.accept_ra"] = 1

cookbook_file '/etc/cloud/cloud.cfg.d/99-custom-networking.cfg' do
  # This should apply to 8+
  not_if { node.centos6? || node.centos7? || kitchen? }
  owner 'root'
  group 'root'
  mode '0644'
end

# Remove once we've ported over all cookbooks to fb_yum_repos
node.default['fb_yum_repos']['manage_repos'] = false

include_recipe 'fb_init::iptables_settings'

to_remove = %w{
  rpcbind
  abrt
}

# c8s and later preinstall cockpit, do not want
unless node.centos7?
  to_remove += %w{
    cockpit-system
    cockpit-ws
    cockpit-bridge
  }
end

package to_remove do
  action :remove
end

# 32-bit systemd doesn't belong here
package 'systemd-libs' do
  arch 'i686'
  action :remove
end

node.default['fb_syslog']['rsyslog_early_lines'] += [
  'global(workDirectory="/var/lib/rsyslog")',
  'module(load="imjournal" UsePid="system" FileCreateMode="0644"' +
    ' StateFile="imjournal.state")',
]
