# frozen_string_literal: true

module Asher
  module Resources
    # Operations on invoices. Accessed via `client.invoices`.
    class Invoices
      def initialize(http_client)
        @http_client = http_client
      end

      # GET /v1/invoices
      # `status` is an optional exact-match filter (e.g. "DRAFT", "PAID").
      def list(page: nil, limit: nil, status: nil)
        query = Util.compact(page: page, limit: limit, status: status)
        response = @http_client.request(method: :get, path: "/v1/invoices", query: query)

        items = (response["invoices"] || []).map { |item| Types::Invoice.new(item) }
        ListObject.new(data: items, total: response["total"])
      end

      # Lazily walks every page, yielding Types::Invoice one at a time.
      def list_auto_paging(limit: nil, status: nil)
        Enumerator.new do |yielder|
          page = 1

          loop do
            result = list(page: page, limit: limit, status: status)
            break if result.data.empty?

            result.data.each { |item| yielder << item }
            page += 1
          end
        end
      end

      # POST /v1/invoices (idempotent)
      # `product_id` picks which of your products to show at checkout; omit
      # it to use your default product. `currency` is optional: amounts are
      # always in your account's currency, so if sent it must match it.
      def create(customer_name:, amount:, notes: nil, due_date: nil, asset_id: nil,
                 customer_email: nil, currency: nil, product_id: nil, idempotency_key: nil)
        body = Util.compact(
          notes: notes,
          amount: amount,
          due_date: due_date,
          asset_id: asset_id,
          customer_name: customer_name,
          customer_email: customer_email,
          currency: currency,
          product_id: product_id
        )

        response = @http_client.request(method: :post, path: "/v1/invoices", body: body,
                                        idempotency_key: idempotency_key)
        Types::Invoice.new(response["invoice"])
      end

      # PUT /v1/invoices/{id}
      # Only DRAFT invoices can be edited — the server returns a 400
      # (surfaced as Errors::InvalidRequestError) otherwise; the SDK
      # doesn't special-case this.
      # Omit `product_id` to keep the current product; 0 goes back to the
      # default.
      def update(id, customer_name:, amount:, notes: nil, due_date: nil, asset_id: nil,
                 customer_email: nil, currency: nil, product_id: nil)
        body = Util.compact(
          notes: notes,
          amount: amount,
          due_date: due_date,
          asset_id: asset_id,
          customer_name: customer_name,
          customer_email: customer_email,
          currency: currency,
          product_id: product_id
        )

        response = @http_client.request(method: :put, path: "/v1/invoices/#{id}", body: body)
        Types::Invoice.new(response["invoice"])
      end

      # POST /v1/invoices/{id}/send (idempotent)
      # No resource payload — returns the {status, message} envelope.
      #
      # Named `send_invoice` rather than `send` so it doesn't shadow
      # Ruby's built-in Object#send (Kernel#send) on this resource object.
      def send_invoice(id, idempotency_key: nil)
        response = @http_client.request(method: :post, path: "/v1/invoices/#{id}/send",
                                        idempotency_key: idempotency_key)
        Types::ActionResult.new(response)
      end
    end
  end
end
