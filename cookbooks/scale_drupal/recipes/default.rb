#
# Cookbook Name:: scale_drupal
# Recipe:: default
#
# Copyright 2016, Southern California Linux Expo
#
# All rights reserved - Do Not Redistribute
#

base_dir = 'web'
settings_source = 'settings-drupal10.php.erb'
settings_dst_file = 'settings.chef.php'
if node['hostname'] == 'scale-web-centos10'
  node.default['scale_drupal']['mysql_host'] =
    'scale-drupal-newsite.cluster-c19nohpiwnoo.us-east-1.rds.amazonaws.com'
elsif node['hostname'] == 'scale-web-centos10-staging'
  node.default['scale_drupal']['mysql_host'] =
    'scale-drupal-newsite-staging1.cluster-c19nohpiwnoo.us-east-1.' +
    'rds.amazonaws.com'
end
settings_dest = "#{base_dir}/sites/default/#{settings_dst_file}"

# Test on staging first
staging = node['hostname'] == 'scale-web-centos10-staging'

package 'awscli2' do
  action :upgrade
end

include_recipe 'scale_misc::rds_cert'

cookbook_file '/usr/local/bin/deploy_site' do
  source 'deploy_site'
  owner 'root'
  group 'root'
  mode '0755'
end

cookbook_file '/usr/local/bin/deploy_legacy_sites' do
  source 'deploy_legacy_sites'
  owner 'root'
  group 'root'
  mode '0755'
end

# This user owns the drupal code, apache just reads it via the group
if staging
  user 'drupaldeploy' do
    comment 'Deploy user'
    system true
    group 'apache'
    home '/home/drupaldeploy'
    manage_home true
    shell '/sbin/nologin'
  end
end

# We don't want to deploy the site on every single run,
# but if we don't *have* the site yet, deploy it
execute '/usr/local/bin/deploy_site' do
  creates '/home/drupal/scale-drupal'
end

execute '/usr/local/bin/deploy_legacy_sites' do
  creates '/home/webroot/'
end

# Make the deploy user own the site folder. Must come after deploy_site,
# which skips the clone if this folder already exists
if staging
  directory '/home/drupal/scale-drupal' do
    owner 'drupaldeploy'
    group 'apache'
    mode '0755'
  end
end

# Ensure existance of drupal directories
%W{
  /home/drupal/scale-drupal/#{base_dir}
  /home/drupal/scale-drupal/#{base_dir}/sites
  /home/drupal/scale-drupal/#{base_dir}/sites/default
}.each do |tmpdir|
  directory tmpdir do
    owner staging ? 'drupaldeploy' : 'root'
    group staging ? 'apache' : 'root'
    mode '0755'
  end
end

# Legacy sites stay root-owned
directory '/home/webroot/' do
  owner 'root'
  group 'root'
  mode '0755'
end

# Ensure existance of tmp directories required by drupal
%W{
  /home/drupal/scale-drupal/#{base_dir}/sites/default/files
  /home/drupal/scale-drupal/#{base_dir}/sites/default/files/css
  /home/drupal/scale-drupal/db
}.each do |tmpdir|
  directory tmpdir do
    owner 'root'
    group 'apache'
    mode '0775'
  end
end

template "/home/drupal/scale-drupal/#{settings_dest}" do
  source settings_source
  owner 'root'
  group 'apache'
  mode '0640'
end

# new stuff is py3
restore_source = 'restore-drupal-static3.py.erb'
backup_source = 'backup-drupal-static3.sh.erb'

template '/usr/local/bin/backup-drupal-static.sh' do
  owner 'root'
  group 'root'
  mode '0755'
  source backup_source
end

template '/usr/local/bin/restore-drupal-static.py' do
  owner 'root'
  group 'root'
  mode '0755'
  source restore_source
end

execute '/usr/local/bin/restore-drupal-static.py' do
  creates '/home/drupal/scale-drupal/httpdocs/sites/default/files'
end

if node['env'] == 'prod'
  node.default['fb_cron']['jobs']['drupal_backup'] = {
    'time' => '30 0,12 * * *',
    'command' => '/usr/local/bin/backup-drupal-static.sh >/dev/null',
  }
end
