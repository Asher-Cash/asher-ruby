# frozen_string_literal: true

require_relative "lib/asher/version"

Gem::Specification.new do |spec|
  spec.name = "asher"
  spec.version = Asher::VERSION
  spec.authors = ["Asher"]
  spec.email = ["support@asher.cash"]

  spec.summary = "Ruby client library for the Asher API"
  spec.description = "Official Ruby SDK for Asher, a crypto-to-fiat payment processor for African " \
                     "businesses. Create payment links and invoices, list transactions and " \
                     "customers, and verify webhook signatures."
  spec.homepage = "https://asher.cash"
  spec.license = "MIT"

  spec.required_ruby_version = ">= 3.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/asher-cash/asher-ruby"
  spec.metadata["changelog_uri"] = "https://github.com/asher-cash/asher-ruby/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.glob("lib/**/*.rb") + %w[README.md LICENSE.txt asher.gemspec Gemfile]
  spec.require_paths = ["lib"]

  # Deliberately zero runtime dependencies — HTTP via stdlib Net::HTTP,
  # idempotency keys via stdlib SecureRandom, signatures via stdlib OpenSSL.
  spec.add_development_dependency "rspec", "~> 3.13"
  spec.add_development_dependency "rubocop", "~> 1.65"
end
