# frozen_string_literal: true

require "openssl"
require "json"

module Asher
  # Verifies inbound webhook deliveries from Asher and parses them into an
  # Asher::Types::Event. This is a local helper only — it does not make any
  # network calls.
  #
  # Asher signs webhook bodies with an `Asher-Signature` header shaped like:
  #
  #   Asher-Signature: t=1699999999,v1=<hex-encoded-hmac-sha256>
  #
  # This follows the same scheme Stripe uses for its webhooks.
  module Webhook
    DEFAULT_TOLERANCE = 300 # seconds

    module_function

    # payload: the *raw* request body bytes/String exactly as received
    #   (do not re-serialize a parsed JSON object — that can reorder or
    #   reformat fields and break the signature).
    # sig_header: the raw `Asher-Signature` header value.
    # secret: the webhook signing secret from the Asher dashboard.
    # tolerance: max allowed drift (seconds) between the signed timestamp
    #   and now, to guard against replay attacks. Defaults to 300 (5 min).
    #
    # Returns an Asher::Types::Event on success. Raises
    # Asher::Errors::SignatureVerificationError on any failure (malformed
    # header, signature mismatch, or expired timestamp) — the exception
    # message says which.
    def construct_event(payload:, sig_header:, secret:, tolerance: DEFAULT_TOLERANCE)
      timestamp, signature = parse_signature_header(sig_header)
      verify_signature!(payload: payload, timestamp: timestamp, signature: signature, secret: secret,
                        tolerance: tolerance)

      data =
        begin
          JSON.parse(payload)
        rescue JSON::ParserError => e
          raise Errors::SignatureVerificationError.new(
            "Signature was valid, but the payload could not be parsed as JSON: #{e.message}",
            status_code: nil, body: nil
          )
        end

      Types::Event.new(data)
    end

    # Splits "t=123,v1=abc" into ["123", "abc"].
    def parse_signature_header(sig_header)
      if sig_header.nil? || sig_header.to_s.strip.empty?
        raise Errors::SignatureVerificationError.new(
          "Missing Asher-Signature header", status_code: nil, body: nil
        )
      end

      pairs = sig_header.split(",").each_with_object({}) do |part, memo|
        key, value = part.split("=", 2)
        memo[key.strip] = value.strip if key && value
      end

      timestamp = pairs["t"]
      signature = pairs["v1"]

      if timestamp.nil? || signature.nil?
        raise Errors::SignatureVerificationError.new(
          "Unable to extract a timestamp (t) and signature (v1) from the Asher-Signature header: #{sig_header.inspect}",
          status_code: nil, body: nil
        )
      end

      [timestamp, signature]
    end
    private_class_method :parse_signature_header

    def verify_signature!(payload:, timestamp:, signature:, secret:, tolerance:)
      signed_payload = "#{timestamp}.#{payload}"
      expected_signature = OpenSSL::HMAC.hexdigest("SHA256", secret, signed_payload)

      unless constant_time_compare(expected_signature, signature)
        raise Errors::SignatureVerificationError.new(
          "Signature mismatch: the computed HMAC does not match the 'v1' value in the Asher-Signature header",
          status_code: nil, body: nil
        )
      end

      begin
        signed_at = Integer(timestamp)
      rescue ArgumentError, TypeError
        raise Errors::SignatureVerificationError.new(
          "Invalid timestamp in Asher-Signature header: #{timestamp.inspect}",
          status_code: nil, body: nil
        )
      end

      return if (Time.now.to_i - signed_at).abs <= tolerance

      raise Errors::SignatureVerificationError.new(
        "Timestamp outside the tolerance zone (#{tolerance}s) — the webhook may be a replay, " \
        "or your clock may be skewed",
        status_code: nil, body: nil
      )
    end
    private_class_method :verify_signature!

    # Constant-time string comparison to avoid leaking timing information
    # about how much of the signature matched. Uses Ruby's built-in
    # OpenSSL.secure_compare rather than a hand-rolled loop, and rescues
    # its ArgumentError on mismatched lengths (it's fine — that just means
    # "not equal").
    def constant_time_compare(expected, actual)
      OpenSSL.secure_compare(expected.to_s, actual.to_s)
    rescue ArgumentError
      false
    end
    private_class_method :constant_time_compare
  end
end
