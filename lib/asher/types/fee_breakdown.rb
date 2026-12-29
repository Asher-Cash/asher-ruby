# frozen_string_literal: true

module Asher
  module Types
    # How the fee on a payment was worked out, in the payment's local
    # currency.
    #
    # `fee_bearer` says who paid the fee: "merchant" (you) or "customer".
    # `vat_amount` is charged on the platform fee only. `processing_fee` is
    # what the customer paid on top of `base_amount`, VAT included, when they
    # bore the fee. `merchant_settlement` is what you receive after fees.
    class FeeBreakdown
      attr_reader :fee_bearer, :base_amount, :platform_fee, :vat_amount, :vat_percent,
                  :processing_fee, :total_charged, :merchant_settlement

      def initialize(data)
        data = Util.stringify_keys(data)

        @fee_bearer = data["fee_bearer"]
        @base_amount = data["base_amount"]
        @platform_fee = data["platform_fee"]
        @vat_amount = data["vat_amount"]
        @vat_percent = data["vat_percent"]
        @processing_fee = data["processing_fee"]
        @total_charged = data["total_charged"]
        @merchant_settlement = data["merchant_settlement"]
      end
    end
  end
end
