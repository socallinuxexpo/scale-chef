def self.test_remote_client_rb_extra_code(_hostname)
  <<~EOF

    follow_client_key_symlink true
    client_fork false
    no_lazy_load false
    local_key_generation true
    json_attribs '/etc/chef/runlist.json'
    # fb_users needs node['etc']
    ohai.optional_plugins ||= []
    ohai.optional_plugins += [:Passwd]
    ohai.critical_plugins ||= []
    ohai.critical_plugins += [:Passwd]
  EOF
end
