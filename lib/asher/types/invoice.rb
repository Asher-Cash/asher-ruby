# frozen_string_literal: true

module Asher
  module Types
    # An invoice. `status` is an open string enum (e.g. "DRAFT", "SENT",
    # "PAID") — the server may add new values over time, so don't match on
    # a closed list.
    class Invoice
      attr_reader :id, :notes, :amount, :currency, :status, :due_date, :asset_id,
                  :asset_symbol, :network, :deposit_address, :customer_name,
                  :invoice_number, :customer_email, :business_name, :created_at,
                  :product_id, :product_name

      def initialize(data)
        data = Util.stringify_keys(data)

        @id = data["id"]
        @notes = data["notes"]
        @amount = data["amount"]
        @currency = data["currency"]
        @status = data["status"]
        @due_date = Util.parse_time(data["due_date"])
        @asset_id = data["asset_id"]
        @asset_symbol = data["asset_symbol"]
        @network = data["network"]
        @deposit_address = data["deposit_address"]
        @customer_name = data["customer_name"]
        @invoice_number = data["invoice_number"]
        @customer_email = data["customer_email"]
        @business_name = data["business_name"]
        @created_at = Util.parse_time(data["created_at"])
        # The product shown at checkout. nil means your account's default product.
        @product_id = data["product_id"]
        @product_name = data["product_name"]
      end
    end
  end
end
