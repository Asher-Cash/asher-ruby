# frozen_string_literal: true

module Asher
  module Resources
    # Operations on customers. Accessed via `client.customers`.
    class Customers
      def initialize(http_client)
        @http_client = http_client
      end

      # GET /v1/customers
      # `search` is an optional free-text filter over name/email/phone.
      def list(page: nil, limit: nil, search: nil)
        query = Util.compact(page: page, limit: limit, search: search)
        response = @http_client.request(method: :get, path: "/v1/customers", query: query)

        items = (response["customers"] || []).map { |item| Types::Customer.new(item) }
        ListObject.new(data: items, total: response["total"])
      end

      # Lazily walks every page, yielding Types::Customer one at a time.
      def list_auto_paging(limit: nil, search: nil)
        Enumerator.new do |yielder|
          page = 1

          loop do
            result = list(page: page, limit: limit, search: search)
            break if result.data.empty?

            result.data.each { |item| yielder << item }
            page += 1
          end
        end
      end

      # POST /v1/customers (idempotent)
      def create(email:, name: nil, phone: nil, notes: nil, idempotency_key: nil)
        body = Util.compact(name: name, email: email, phone: phone, notes: notes)

        response = @http_client.request(method: :post, path: "/v1/customers", body: body,
                                        idempotency_key: idempotency_key)
        Types::Customer.new(response["customer"])
      end

      # PUT /v1/customers/{id}
      #
      # Replaces the customer's details: any field you leave out is cleared,
      # so pass the current value of everything you want to keep.
      def update(id, email:, name: nil, phone: nil, notes: nil)
        body = Util.compact(email: email, name: name, phone: phone, notes: notes)
        response = @http_client.request(method: :put, path: "/v1/customers/#{id}", body: body)
        Types::Customer.new(response["customer"])
      end
    end
  end
end
