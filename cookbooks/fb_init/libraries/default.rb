module Scale
  class Helpers
    # Limit to the strong TLSv1.2 ciphers. These aren't PQ-ready,
    # but for the TLSv1.2 clients out there, these are the strongest.
    TLS12_CIPHERS = [
      'ECDHE-ECDSA-AES256-GCM-SHA384',
      'ECDHE-RSA-AES256-GCM-SHA384',
      'ECDHE-ECDSA-CHACHA20-POLY1305',
      'ECDHE-RSA-CHACHA20-POLY1305',
      'ECDHE-ECDSA-AES128-GCM-SHA256',
      'ECDHE-RSA-AES128-GCM-SHA256',
    ].join(':').freeze

    # TLSv1.3 - the defaults are fine, but we want AES first.
    TLS13_CIPHERS = [
      'TLS_AES_256_GCM_SHA384',
      'TLS_CHACHA20_POLY1305_SHA256',
      'TLS_AES_128_GCM_SHA256',
    ].join(':').freeze
  end
end
