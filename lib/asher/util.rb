# frozen_string_literal: true

require "time"

module Asher
  # Small internal helpers shared across the SDK. Not part of the public API.
  module Util
    module_function

    # Drops keys whose value is nil, so we never serialize `null` for
    # request params/bodies the caller simply didn't pass.
    def compact(hash)
      hash.compact
    end

    # Parses an ISO-8601-ish datetime (or date) string into a Time, returning
    # nil for absent/blank/unparseable values instead of raising.
    def parse_time(value)
      return nil if value.nil?
      return nil if value.respond_to?(:empty?) && value.empty?

      Time.parse(value.to_s)
    rescue ArgumentError, TypeError
      nil
    end

    # Recursively stringifies hash keys one level deep (JSON responses come
    # back with string keys already, but this keeps type constructors
    # tolerant of symbol-keyed hashes too, e.g. in tests).
    def stringify_keys(hash)
      (hash || {}).each_with_object({}) { |(k, v), memo| memo[k.to_s] = v }
    end
  end
end
