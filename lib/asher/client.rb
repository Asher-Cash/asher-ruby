# frozen_string_literal: true

module Asher
  # The main entry point for the SDK.
  #
  #   client = Asher::Client.new(api_key: "sk_test_...")
  #   client.payment_links.create(title: "Invoice #42", amount: 25.0, currency: "USD")
  #
  class Client
    DEFAULT_BASE_URL = "https://api.asher.cash"
    DEFAULT_MAX_RETRIES = 2
    DEFAULT_TIMEOUT = 30 # seconds

    attr_reader :api_key, :base_url, :max_retries, :timeout, :payment_links, :invoices, :transactions, :customers

    # api_key: your Asher secret key (sk_test_... or sk_live_...) — required.
    #   Which environment you operate in is determined entirely by the key.
    # base_url: override the API host (rarely needed outside of testing
    #   against a local/staging backend). Defaults to https://api.asher.cash.
    # max_retries: max retry attempts for network errors/429/5xx, on top of
    #   the initial attempt. Defaults to 2 (3 attempts total).
    # timeout: per-request open/read timeout in seconds. Defaults to 30.
    def initialize(api_key:, base_url: nil, max_retries: nil, timeout: nil)
      raise ArgumentError, "api_key is required" if api_key.nil? || api_key.to_s.strip.empty?

      @api_key = api_key
      @base_url = (base_url || DEFAULT_BASE_URL).sub(%r{/+\z}, "")
      @max_retries = max_retries || DEFAULT_MAX_RETRIES
      @timeout = timeout || DEFAULT_TIMEOUT

      http_client = HTTPClient.new(self)

      @payment_links = Resources::PaymentLinks.new(http_client)
      @invoices = Resources::Invoices.new(http_client)
      @transactions = Resources::Transactions.new(http_client)
      @customers = Resources::Customers.new(http_client)
    end
  end
end
