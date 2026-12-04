accept_env = %w{
  LANG
  LC_CTYPE
  LC_NUMERIC
  LC_TIME
  LC_COLLATE
  LC_MONETARY
  LC_MESSAGES
  LC_IDENTIFICATION
  LC_ALL
  LANGUAGE
  LC_PAPER
  LC_NAME
  LC_ADDRESS
  LC_TELEPHONE
  LC_MEASUREMENT
}

default['scale_ssh'] = {
  'keys' => {},
  'sshd_config' => {
    'AcceptEnv' => accept_env,
    'AuthorizedKeysFile' => '/etc/ssh/authorized_keys/%u',
    'ChallengeResponseAuthentication' => false,
    'GSSAPIAuthentication' => false,
    'GSSAPICleanupCredentials' => false,
    'KexAlgorithms' => [
      # preferred PQ
      'mlkem768x25519-sha256',
      # PQ, supported since OpenSSH 8.5 in 2021
      'sntrup761x25519-sha512',
      # non-PQ for even older clients
      'curve25519-sha256',
    ].join(','),
    'HostKeyAlgorithms' => [
      # PQ
      'ssh-mldsa44-ed25519',
      # non-PQ, fallback for now, until we know all clients are
      # updated
      'ssh-ed25519',
    ].join(','),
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
    # TODO:
    # 'PubkeyAcceptedAlgorithms' => [
    #   'ssh-mldsa44-ed25519',
    #   'ssh-ed25519',
    # ].join(','),
    'PasswordAuthentication' => false,
    'Subsystem' => 'sftp /usr/libexec/openssh/sftp-server',
    'SyslogFacility' => 'AUTHPRIV',
    'UseDNS' => false,
    'UsePAM' => true,
    'X11Forwarding' => true,
  },
}
