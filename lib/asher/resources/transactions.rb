# frozen_string_literal: true

module Asher
  module Resources
    # Read-only operations on transactions. Accessed via `client.transactions`.
    # Transactions are produced by completed payments — there is no create.
    class Transactions
      def initialize(http_client)
        @http_client = http_client
      end

      # GET /v1/transactions
      # All filters optional. `date_from`/`date_to` are ISO date strings;
      # `search` matches free text against tx hash/customer/etc.
      def list(page: nil, limit: nil, status: nil, search: nil, date_from: nil, date_to: nil)
        query = Util.compact(
          page: page, limit: limit, status: status, search: search,
          date_from: date_from, date_to: date_to
        )
        response = @http_client.request(method: :get, path: "/v1/transactions", query: query)

        items = (response["transactions"] || []).map { |item| Types::Transaction.new(item) }
        ListObject.new(data: items, total: response["total"])
      end

      # Lazily walks every page, yielding Types::Transaction one at a time.
      def list_auto_paging(limit: nil, status: nil, search: nil, date_from: nil, date_to: nil)
        Enumerator.new do |yielder|
          page = 1

          loop do
            result = list(page: page, limit: limit, status: status, search: search, date_from: date_from,
                          date_to: date_to)
            break if result.data.empty?

            result.data.each { |item| yielder << item }
            page += 1
          end
        end
      end

      # GET /v1/transactions/export
      # Same filters as `list`, but unpaginated — exports everything
      # matching. Returns the raw CSV response body as a String (not the
      # standard JSON envelope); it's up to the caller to write it to a
      # file, parse it, stream it back in a Rails response, etc.
      def export(status: nil, search: nil, date_from: nil, date_to: nil)
        query = Util.compact(status: status, search: search, date_from: date_from, date_to: date_to)
        @http_client.request(method: :get, path: "/v1/transactions/export", query: query, raw_response: true)
      end
    end
  end
end
