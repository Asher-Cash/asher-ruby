# frozen_string_literal: true

module Asher
  module Types
    # A payment link. Fields marked nullable in the API may be nil here.
    class PaymentLink
      attr_reader :id, :slug, :title, :amount, :asset_id, :currency, :is_active,
                  :expires_at, :min_amount, :max_amount, :description, :asset_symbol,
                  :redirect_url, :payment_count, :is_fixed_amount, :is_single_use,
                  :is_recurring, :source, :total_collected, :created_at,
                  :product_id, :product_name

      def initialize(data)
        data = Util.stringify_keys(data)

        @id = data["id"]
        @slug = data["slug"]
        @title = data["title"]
        @amount = data["amount"]
        @asset_id = data["asset_id"]
        @currency = data["currency"]
        @is_active = data["is_active"]
        @expires_at = Util.parse_time(data["expires_at"])
        @min_amount = data["min_amount"]
        @max_amount = data["max_amount"]
        @description = data["description"]
        @asset_symbol = data["asset_symbol"]
        @redirect_url = data["redirect_url"]
        @payment_count = data["payment_count"]
        @is_fixed_amount = data["is_fixed_amount"]
        @is_single_use = data["is_single_use"]
        @is_recurring = data["is_recurring"]
        @source = data["source"]
        @total_collected = data["total_collected"]
        @created_at = Util.parse_time(data["created_at"])
        # The product shown at checkout. nil means your account's default product.
        @product_id = data["product_id"]
        @product_name = data["product_name"]
      end
    end
  end
end
