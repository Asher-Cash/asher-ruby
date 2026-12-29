# frozen_string_literal: true

module Asher
  module Types
    # A customer record, aggregated from that customer's transaction
    # history.
    class Customer
      attr_reader :id, :email, :name, :phone, :notes, :total_spent,
                  :transaction_count, :last_transaction_at, :created_at,
                  :total_spent_local

      def initialize(data)
        data = Util.stringify_keys(data)

        @id = data["id"]
        @email = data["email"]
        @name = data["name"]
        @phone = data["phone"]
        @notes = data["notes"]
        @total_spent = data["total_spent"]
        @transaction_count = data["transaction_count"]
        @last_transaction_at = Util.parse_time(data["last_transaction_at"])
        @created_at = Util.parse_time(data["created_at"])
        # Total in your account's currency. nil when no payment has a local value.
        @total_spent_local = data["total_spent_local"]
      end
    end
  end
end
