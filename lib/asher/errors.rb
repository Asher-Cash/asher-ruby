# frozen_string_literal: true

module Asher
  module Errors
    # Base class for every exception this SDK raises. Rescue this to catch
    # any Asher-specific failure (as opposed to, say, an ArgumentError from
    # a caller misusing the client).
    class AsherError < StandardError
      # HTTP status code, if this error came from an API response. nil for
      # connection-level failures.
      attr_reader :status_code

      # Raw parsed JSON body of the error response (a Hash), if any.
      attr_reader :body

      def initialize(message = nil, status_code: nil, body: nil)
        super(message)
        @status_code = status_code
        @body = body
      end
    end

    # HTTP 401 — missing or invalid API key.
    class AuthenticationError < AsherError; end

    # HTTP 403 — the API key is valid but lacks the scope required for this
    # route.
    class PermissionError < AsherError; end

    # HTTP 404 — the requested resource does not exist.
    class NotFoundError < AsherError; end

    # HTTP 400 / 422 — the request was rejected as invalid. Server messages
    # are generic (e.g. "Bad request."), not field-level.
    class InvalidRequestError < AsherError; end

    # HTTP 429 — too many requests.
    class RateLimitError < AsherError
      # Seconds the server asked us to wait before retrying, taken from the
      # response body's `retry_after` (or the `Retry-After` header). May be
      # nil if the server didn't provide one.
      attr_reader :retry_after

      def initialize(message = nil, status_code: nil, body: nil, retry_after: nil)
        super(message, status_code: status_code, body: body)
        @retry_after = retry_after
      end
    end

    # Any other non-2xx response the SDK doesn't have a more specific class
    # for.
    class ApiError < AsherError; end

    # A network-level failure (timeout, DNS failure, connection reset,
    # etc.) after retries have been exhausted — no HTTP response was ever
    # received.
    class ConnectionError < AsherError; end

    # Raised by Asher::Webhook.construct_event when signature verification
    # fails, for any reason (malformed header, signature mismatch, or an
    # expired timestamp). The message says which check failed.
    class SignatureVerificationError < AsherError; end
  end
end
