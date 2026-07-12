# frozen_string_literal: true

module Asher
  # Returned by every resource's `list` method: one page of results plus the
  # grand total matching the query (across all pages, not just this one).
  class ListObject
    include Enumerable

    # Array of typed resource objects for this page (e.g. Array<Types::Customer>).
    attr_reader :data

    # Total number of records matching the query, across all pages.
    attr_reader :total

    def initialize(data:, total:)
      @data = data
      @total = total
    end

    # Delegate enumeration to `data` so `list_object.each`, `.map`, `.first`
    # etc. work directly on the page's items without reaching into `.data`.
    def each(&block)
      data.each(&block)
    end
  end
end
