# frozen_string_literal: true

module Asher
  module Types
    # A verified webhook event, as returned by Asher::Webhook.construct_event.
    #
    # `data` is intentionally a loosely-typed Hash (with string keys) rather
    # than a strict per-event-type class — its shape varies by `type`
    # ("payment.succeeded" / "payment.failed" / "invoice.paid" carry a
    # transaction-shaped payload; "ping" carries just a "message" string).
    class Event
      attr_reader :id, :type, :created, :data

      def initialize(payload)
        payload = Util.stringify_keys(payload)

        @id = payload["id"]
        @type = payload["type"]
        @created = payload["created"]
        @data = payload["data"]
      end
    end
  end
end
