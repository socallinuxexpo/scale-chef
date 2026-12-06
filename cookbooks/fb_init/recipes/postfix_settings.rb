{
  'abuse' => 'postmaster',
  'decode' => 'root',
  'postmaster' => 'root',
  'root' => 'scale-infra@lists.linuxfests.org',
  'scale-voicemail' => 'scale-chairs',
  'spam' => 'postmaster',
  'MAILER-DAEMON' => 'postmaster',
}.each do |src, dst|
  node.default['fb_postfix']['aliases'][src] = dst
end

if kitchen? || File.exist?('/etc/postfix/skip_mailgun')
  Chef::Log.warn('fb_init: Skipping mailgun postfix setup!')
  {
    'smtp_tls_security_level' => 'may',
  }.each do |k, v|
    node.default['fb_postfix']['main.cf'][k] = v
  end
elsif File.exist?('/etc/sasl_passwd')
  if node.el_min_version?(10) || node.eln?
    map_type = 'lmdb'
  else
    map_type = 'hash'
  end
  {
    'smtp_sasl_auth_enable' => 'yes',
    'relayhost' => 'smtp.mailgun.org',
    'smtp_sasl_security_options' => 'noanonymous',
    'smtp_sasl_password_maps' => "#{map_type}:/etc/postfix/sasl_passwd",
    # don't send the mailgun password over plain-text
    'smtp_tls_security_level' => 'secure',
    'smtp_tls_CAfile' => '/etc/pki/tls/certs/ca-bundle.crt',
    # TLS to mailgun is mandatory, so we can require our strong list
    # (tls_high_cipherlist, set below) for TLS 1.2
    'smtp_tls_mandatory_ciphers' => 'high',
  }.each do |k, v|
    node.default['fb_postfix']['main.cf'][k] = v
  end

  node.default['fb_postfix']['sasl_passwd']['smtp.mailgun.org'] =
    File.read('/etc/sasl_passwd').chomp.split(' ')[1]
else
  fail 'fb_init: /etc/sasl_passwd is missing, cannot setup mailgun'
end

{
  'mydomain' => 'localhost',
  # for smtp, where encryption is 'may' - lists' postfix doesn't support this
  # syntax
  #'smtpd_tls_protocols' => '>=TLSv1.2',
  'smtpd_tls_protocols' => '!SSLv2, !SSLv3, !TLSv1, !TLSv1.1',
  # for places where encryption is "must" (things like submission,
  # though as of now we have no such services)
  #'smtpd_tls_mandatory_protocols' => '>=TLSv1.2',
  'smtpd_tls_mandatory_protocols' => '!SSLv2, !SSLv3, !TLSv1, !TLSv1.1',
  'tls_high_cipherlist' => Scale::Helpers::TLS12_CIPHERS,
  # Set to high ciphers only for mandatory-encryption, otherwise
  # people may fallback to unencrypted
  'smtpd_tls_mandatory_ciphers' => 'high',
  'smtpd_tls_received_header' => 'yes',
}.each do |k, v|
  node.default['fb_postfix']['main.cf'][k] = v
end

# Postfix 3.10+ accepts KEM names (like X25519MLKEM768) in
# tls_eecdh_auto_curves; older versions skip them without any error.
# The OpenSSL it links must also offer the group (3.5+).
postconf = '/usr/sbin/postconf'
postfix_version = Gem::Version.new(
  if ::File.exist?(postconf)
    shell_out(postconf, '-h', '-d', 'mail_version').stdout.strip
  else
    '0'
  end,
)

postfix_pq = postfix_version >= Gem::Version.new('3.10')

if postfix_version >= Gem::Version.new('3.11')
  # 3.11's default (?X25519MLKEM768:DEFAULT) already offers ML-KEM
  # without sending its large key share first; nothing to do.
elsif postfix_pq
  # 3.10: list ML-KEM first for inbound. For outbound, some receiving
  # servers choke on the large ML-KEM key share, so lead with a classical
  # one - but make it P-384, the only classical group still considered
  # safe (256-bit curves like X25519 and P-256 are suspect). Servers that
  # want ML-KEM can still ask for it.
  #
  # X25519 and P-256 stay in both lists as a last resort: SMTP TLS is
  # opportunistic, and a weak group beats falling back to plaintext.
  node.default['fb_postfix']['main.cf']['tls_eecdh_auto_curves'] =
    'X25519MLKEM768 secp384r1 X25519 prime256v1'
  node.default['fb_postfix']['master.cf']['smtp']['unix']['command'] =
    'smtp -o { tls_eecdh_auto_curves = ' +
    'secp384r1 X25519MLKEM768 X25519 prime256v1 }'
else
  # Older Postfix (EL9: 3.5, EL10: 3.8) can't do ML-KEM at all, and its
  # built-in default puts X25519 first. Prefer P-384, the only classical
  # group still considered safe, falling back to the 256-bit curves
  # rather than plaintext.
  node.default['fb_postfix']['main.cf']['tls_eecdh_auto_curves'] =
    'secp384r1 X25519 prime256v1'
end
