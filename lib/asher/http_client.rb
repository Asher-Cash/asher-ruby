# frozen_string_literal: true

require "net/http"
require "uri"
require "json"
require "securerandom"

module Asher
  # Internal: wraps Net::HTTP with Asher's auth, idempotency, retry, and
  # error-mapping behavior. Resource classes talk to the API exclusively
  # through this; it is not part of the public API.
  class HTTPClient
    NETWORK_ERRORS = [
      Timeout::Error,
      Errno::ECONNREFUSED,
      Errno::ECONNRESET,
      Errno::EHOSTUNREACH,
      Errno::ETIMEDOUT,
      SocketError,
      EOFError,
      OpenSSL::SSL::SSLError,
      Net::OpenTimeout,
      Net::ReadTimeout
    ].freeze

    RETRYABLE_STATUSES = [429, 500, 502, 503, 504].freeze

    REQUEST_CLASSES = {
      get: Net::HTTP::Get,
      post: Net::HTTP::Post,
      put: Net::HTTP::Put,
      delete: Net::HTTP::Delete
    }.freeze

    def initialize(client)
      @client = client
    end

    # method: :get/:post/:put/:delete
    # path: e.g. "/v1/payment-links" (leading slash optional)
    # query: Hash of query params (nils already stripped by caller)
    # body: Hash to be JSON-encoded as the request body, or nil
    # idempotency_key: explicit Idempotency-Key for POSTs; auto-generated if
    #   omitted and method is :post
    # raw_response: when true, returns the raw response body string on
    #   success instead of parsing it as JSON (used by transactions#export,
    #   which returns CSV)
    def request(method:, path:, query: nil, body: nil, idempotency_key: nil, raw_response: false)
      uri = build_uri(path, query)
      max_attempts = @client.max_retries.to_i + 1
      attempt = 0

      loop do
        attempt += 1

        begin
          response = perform(method, uri, body, idempotency_key)
        rescue *NETWORK_ERRORS => e
          if attempt >= max_attempts
            raise Errors::ConnectionError.new(
              "Connection error while calling #{@client.base_url}: #{e.class}: #{e.message}",
              status_code: nil, body: nil
            )
          end

          sleep(backoff_delay(attempt))
          next
        end

        status = response.code.to_i

        if RETRYABLE_STATUSES.include?(status) && attempt < max_attempts
          sleep(delay_for(response, status, attempt))
          next
        end

        return build_result(response, raw_response: raw_response)
      end
    end

    private

    def perform(method, uri, body, idempotency_key)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = @client.timeout
      http.read_timeout = @client.timeout

      http.request(build_request(method, uri, body, idempotency_key))
    end

    def build_request(method, uri, body, idempotency_key)
      request_class = REQUEST_CLASSES.fetch(method) do
        raise ArgumentError, "Unsupported HTTP method: #{method.inspect}"
      end

      req = request_class.new(uri)
      req["Authorization"] = "Bearer #{@client.api_key}"
      req["Accept"] = "application/json"
      req["User-Agent"] = "asher-ruby/#{Asher::VERSION}"

      # Every POST is idempotent per the spec: auto-generate a UUID v4
      # unless the caller supplied their own key.
      req["Idempotency-Key"] = idempotency_key || SecureRandom.uuid if method == :post

      if body
        req["Content-Type"] = "application/json"
        req.body = JSON.generate(body)
      end

      req
    end

    def build_uri(path, query)
      normalized_path = path.start_with?("/") ? path : "/#{path}"
      uri = URI.parse("#{@client.base_url}#{normalized_path}")
      uri.query = URI.encode_www_form(query) if query && !query.empty?
      uri
    end

    def build_result(response, raw_response:)
      status = response.code.to_i

      if status.between?(200, 299)
        return response.body.to_s if raw_response

        parse_json(response.body)
      else
        raise_error(status, parse_json(response.body), response)
      end
    end

    def parse_json(raw)
      return {} if raw.nil? || raw.strip.empty?

      parsed = JSON.parse(raw)
      parsed.is_a?(Hash) ? parsed : {}
    rescue JSON::ParserError
      {}
    end

    def raise_error(status, body, response)
      message = extract_message(body, response)

      case status
      when 401
        raise Errors::AuthenticationError.new(message, status_code: status, body: body)
      when 403
        raise Errors::PermissionError.new(message, status_code: status, body: body)
      when 404
        raise Errors::NotFoundError.new(message, status_code: status, body: body)
      when 400, 422
        raise Errors::InvalidRequestError.new(message, status_code: status, body: body)
      when 429
        raise Errors::RateLimitError.new(message, status_code: status, body: body, retry_after: body["retry_after"])
      else
        raise Errors::ApiError.new(message, status_code: status, body: body)
      end
    end

    def extract_message(body, response)
      body["message"] || body["error"] || response.message
    end

    def delay_for(response, status, attempt)
      if status == 429
        retry_after = extract_retry_after(response)
        return retry_after if retry_after
      end

      backoff_delay(attempt)
    end

    # Prefer the server's Retry-After header, falling back to the
    # `retry_after` field in a 429 JSON body.
    def extract_retry_after(response)
      header = response["Retry-After"]
      return header.to_f if header && !header.to_s.strip.empty?

      body = parse_json(response.body)
      value = body["retry_after"]
      value&.to_f
    end

    # Exponential backoff starting ~0.5s, doubling each attempt, capped at
    # ~8s, plus up to 25% jitter to avoid thundering-herd retries.
    def backoff_delay(attempt)
      base = [0.5 * (2**(attempt - 1)), 8.0].min
      base + (rand * base * 0.25)
    end
  end
end
