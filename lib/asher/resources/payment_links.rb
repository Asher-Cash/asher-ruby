# frozen_string_literal: true

module Asher
  module Resources
    # Operations on payment links. Accessed via `client.payment_links`.
    class PaymentLinks
      def initialize(http_client)
        @http_client = http_client
      end

      # GET /v1/payment-links
      # Returns one page as an Asher::ListObject of Types::PaymentLink.
      def list(page: nil, limit: nil)
        query = Util.compact(page: page, limit: limit)
        response = @http_client.request(method: :get, path: "/v1/payment-links", query: query)

        items = (response["payment_links"] || []).map { |item| Types::PaymentLink.new(item) }
        ListObject.new(data: items, total: response["total"])
      end

      # Lazily walks every page, yielding Types::PaymentLink one at a time.
      # Returns an Enumerator, so `.each`, `.lazy`, `.first(n)`, etc. all
      # work without eagerly fetching every page up front.
      def list_auto_paging(limit: nil)
        Enumerator.new do |yielder|
          page = 1

          loop do
            result = list(page: page, limit: limit)
            break if result.data.empty?

            result.data.each { |item| yielder << item }
            page += 1
          end
        end
      end

      # POST /v1/payment-links (idempotent)
      # `amount` may be omitted/nil for a merchant-sets-amount-at-checkout
      # link. `product_id` picks which of your products to show at checkout;
      # omit it to use your default product.
      def create(title:, amount: nil, asset_id: nil, currency: nil, expires_at: nil,
                 min_amount: nil, max_amount: nil, description: nil, redirect_url: nil,
                 is_fixed_amount: nil, is_single_use: nil, is_recurring: nil,
                 product_id: nil, idempotency_key: nil)
        body = Util.compact(
          title: title,
          amount: amount,
          asset_id: asset_id,
          currency: currency,
          expires_at: expires_at,
          min_amount: min_amount,
          max_amount: max_amount,
          description: description,
          redirect_url: redirect_url,
          is_fixed_amount: is_fixed_amount,
          is_single_use: is_single_use,
          is_recurring: is_recurring,
          product_id: product_id
        )

        response = @http_client.request(
          method: :post, path: "/v1/payment-links", body: body, idempotency_key: idempotency_key
        )
        Types::PaymentLink.new(response["payment_link"])
      end

      # PUT /v1/payment-links/{id}
      #
      # Replaces the link's details: any field you leave out is cleared
      # (leaving out expires_at removes the expiry), so pass the current value
      # of everything you want to keep. The one exception is product_id: left
      # out, the link keeps its product; 0 goes back to your default product.
      # The amount, asset and currency can't be changed.
      def update(id, title:, expires_at: nil, min_amount: nil, max_amount: nil, description: nil,
                 redirect_url: nil, product_id: nil)
        body = Util.compact(
          title: title, expires_at: expires_at, min_amount: min_amount, max_amount: max_amount,
          description: description, redirect_url: redirect_url, product_id: product_id
        )
        response = @http_client.request(method: :put, path: "/v1/payment-links/#{id}", body: body)
        Types::PaymentLink.new(response["payment_link"])
      end

      # PUT /v1/payment-links/{id}/deactivate
      # No resource payload — returns the {status, message} envelope.
      def deactivate(id)
        response = @http_client.request(method: :put, path: "/v1/payment-links/#{id}/deactivate")
        Types::ActionResult.new(response)
      end
    end
  end
end
