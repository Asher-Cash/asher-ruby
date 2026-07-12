# frozen_string_literal: true

module Asher
  module Types
    # Returned by action-style endpoints that don't hand back a resource
    # payload (payment link deactivate, invoice send) — just the envelope's
    # `status`/`message`.
    class ActionResult
      attr_reader :status, :message

      def initialize(data)
        data = Util.stringify_keys(data)
        @status = data["status"]
        @message = data["message"]
      end
    end
  end
end
