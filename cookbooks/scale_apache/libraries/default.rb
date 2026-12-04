module Scale
  class Apache
    # A hash you can use for everything except key/cert
    APACHE_TLS_OPTS = {
      'SSLEngine' => 'on',
      # TLSv1.3 is the only thing that's PQ-safe, but we need 1.2
      # for fallback for now.
      'SSLProtocol' => '-all +TLSv1.3 +TLSv1.2',
      # TLS 1.2 only
      'SSLCipherSuite' => Scale::Helpers::TLS12_CIPHERS,
      # TLS 1.3
      'SSLCipherSuite TLSv1.3' => Scale::Helpers::TLS13_CIPHERS,
      # By recommendation of Mozilla, so that clients without AES
      # hardware support can choose CHACHA20.
      'SSLHonorCipherOrder' => 'off',
      'SSLCompression' => 'off',
      # EL9's crypto-policies set OpenSSL groups without ML-KEM (EL10's
      # include it), so set them explicitly. Requires OpenSSL >= 3.5.
      'SSLOpenSSLConfCmd Groups' => 'X25519MLKEM768/X25519:secp256r1:secp384r1',
    }.freeze
  end
end
