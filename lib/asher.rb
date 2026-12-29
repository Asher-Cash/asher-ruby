# frozen_string_literal: true

require "json"
require "net/http"
require "openssl"
require "securerandom"
require "time"
require "uri"

require_relative "asher/version"
require_relative "asher/util"
require_relative "asher/errors"
require_relative "asher/list_object"

require_relative "asher/types/action_result"
require_relative "asher/types/payment_link"
require_relative "asher/types/invoice"
require_relative "asher/types/fee_breakdown"
require_relative "asher/types/transaction"
require_relative "asher/types/customer"
require_relative "asher/types/event"

require_relative "asher/http_client"

require_relative "asher/resources/payment_links"
require_relative "asher/resources/invoices"
require_relative "asher/resources/transactions"
require_relative "asher/resources/customers"

require_relative "asher/webhook"
require_relative "asher/client"

# Asher's official Ruby SDK.
#
# See Asher::Client for the main entry point, and Asher::Webhook for
# verifying inbound webhook deliveries.
module Asher
end
