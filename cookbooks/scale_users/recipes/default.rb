#
# Cookbook Name:: scale_users
# Recipe:: default
#
# Copyright 2016, Southern California Linux Expo
#
# All rights reserved - Do Not Redistribute
#

admins = {
  'dcavalca' => '1001',
  'phil' => '1002',
  'bwann' => '1003',
  'ilan' => '1004',
  'bala' => '1005',
  'jhoblitt' => '1006',
  'ron' => '1007',
  'leiz' => '1008',
  'btmash' => '1009',
  'drupalphil' => '1010',
  'rothgar' => '1011',
  'cbsmith' => '1012',
  'karen' => '1013',
  'celeste' => '1014',
  'kcb' => '1015',
}

non_admins = {
  'drupaldeploy' => '1016',
}

admins.each do |user, uid|
  user user do
    uid uid
    group 'users'
    home "/home/#{user}"
    manage_home true
    shell '/bin/bash'
  end
end

non_admins.each do |user, uid|
  user user do
    uid uid
    group 'users'
    home "/home/#{user}"
    manage_home true
    shell '/bin/bash'
  end
end

group 'sudo' do
  members admins.keys
  system true
  gid node.el_max_version?(8) ? 101 : 1001
end

node.default['fb_sudo']['users']['%sudo']['admins can run anything'] =
  'ALL=NOPASSWD: ALL'

node.default['fb_sudo']['users']['%sudo']['admins can become drupaldeploy'] =
  'ALL=(drupaldeploy) NOPASSWD: ALL'

node.default['fb_sudo']['users']['root']['avoid errors when root sudos'] =
  'ALL=NOPASSWD: ALL'

# SSH public keys are in data_bags/fb_ssh_authorized_keys/<user>.json
