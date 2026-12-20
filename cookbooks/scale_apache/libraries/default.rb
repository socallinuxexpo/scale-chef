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
      # Enforce our order. TLS 1.2 ignores the tiers in Groups below without
      # this, and lets the client pick X25519 over P-384.
      'SSLHonorCipherOrder' => 'on',
      # ... but clients without AES hardware support (those that list
      # CHACHA20 first) still get CHACHA20.
      'SSLOpenSSLConfCmd Options' => 'PrioritizeChaCha',
      'SSLCompression' => 'off',
      # PQ hybrid first; non-PQ TLS 1.3 clients are asked to switch to P-384;
      # X25519/P-256 only for clients that don't support P-384.
      'SSLOpenSSLConfCmd Groups' => 'X25519MLKEM768/secp384r1/X25519:secp256r1',
    }.freeze
  end
end
