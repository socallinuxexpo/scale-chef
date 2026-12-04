#
# Cookbook Name:: scale_apache
# Recipe:: simple
#

%w{
  /var/www
  /var/www/html
}.each do |dir|
  directory dir do
    owner 'root'
    group 'root'
    mode '0755'
  end
end

include_recipe 'scale_apache::common'
include_recipe 'fb_apache'

vhost_config = {
  'DocumentRoot' => '/var/www/html',
  'DirectoryIndex' => 'index.php index.html',
  'Directory /' => {
    'Options' => 'FollowSymLinks',
    'AllowOverride' => 'None',
  },
  'Directory /var/www/html' => {
    'Options' => 'Indexes FollowSymLinks MultiViews',
    'AllowOverride' => 'None',
    'Order' => 'allow,deny',
    'Allow' => 'from all',
    'Require' => 'all granted',
  },
  'Location /server-status' => {
    'SetHandler' => 'server-status',
    'Require' => 'local',
  },
  'LogLevel' => 'warn',
}

{
  'ErrorLog' => '/var/log/httpd/error.log',
  'CustomLog' => '/var/log/httpd/access.log combined',
}.each do |key, val|
  node.default['fb_apache']['sites']['*:80'][key] = val
end

node.default['fb_apache']['sites']['_default_:443'] = vhost_config
{
  'ErrorLog' => '/var/log/httpd/ssl_error.log',
  'CustomLog' => '/var/log/httpd/ssl_access.log combined',
  'SSLCertificateKeyFile' => '/etc/httpd/apache.key',
  'SSLCertificateFile' => '/etc/httpd/apache.crt',
  'SSLCertificateChainFile' => '/etc/httpd/intermediate.pem',
  'FilesMatch "\.(cgi|shtml|phtml|php)$"' => {
    'SSLOptions' => '+StdEnvVars',
  },
  'Directory /var/www/cgi-bin' => {
    'SSLOptions' => '+StdEnvVars',
  },
}.merge(Scale::Apache::APACHE_TLS_OPTS).each do |key, val|
  node.default['fb_apache']['sites']['_default_:443'][key] = val
end
