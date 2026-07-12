# frozen_string_literal: true

module Asher
  module Types
    # A completed (or in-flight) payment. Read-only — transactions are
    # produced by the platform, never created directly through the API.
    class Transaction
      attr_reader :id, :status, :tx_hash, :amount, :asset_id, :network, :invoice_id,
                  :amount_usd, :fee_amount, :customer_id, :local_amount, :fee_currency,
                  :asset_symbol, :asset_network, :customer_email, :payment_link_id,
                  :local_currency, :sender_address, :receiver_address, :created_at

      def initialize(data)
        data = Util.stringify_keys(data)

        @id = data["id"]
        @status = data["status"]
        @tx_hash = data["tx_hash"]
        @amount = data["amount"]
        @asset_id = data["asset_id"]
        @network = data["network"]
        @invoice_id = data["invoice_id"]
        @amount_usd = data["amount_usd"]
        @fee_amount = data["fee_amount"]
        @customer_id = data["customer_id"]
        # Currently always nil server-side (a known backend bug) — don't
        # rely on this field being populated.
        @local_amount = data["local_amount"]
        @fee_currency = data["fee_currency"]
        @asset_symbol = data["asset_symbol"]
        @asset_network = data["asset_network"]
        @customer_email = data["customer_email"]
        @payment_link_id = data["payment_link_id"]
        @local_currency = data["local_currency"]
        @sender_address = data["sender_address"]
        @receiver_address = data["receiver_address"]
        @created_at = Util.parse_time(data["created_at"])
      end
    end
  end
end
