# Asher Ruby

The official Ruby library for the [Asher](https://asher.cash) API — a crypto-to-fiat
payment processor for African businesses. Merchants get paid in stablecoins and settle
to local currency; this SDK wraps Asher's `/v1` REST API so you can create payment
links and invoices, list transactions and customers, and verify webhook deliveries
from a Ruby or Rails server.

Requires Ruby >= 3.0. Zero runtime dependencies — HTTP is done with stdlib
`Net::HTTP`, idempotency keys with stdlib `SecureRandom`, webhook signatures with
stdlib `OpenSSL`.

## Installation

Add this line to your application's Gemfile:

```ruby
gem "asher", git: "https://github.com/Asher-Cash/asher-ruby.git"
```

And then run:

```
$ bundle install
```

## Quickstart

```ruby
require "asher"

client = Asher::Client.new(api_key: ENV.fetch("ASHER_SECRET_KEY"))

payment_link = client.payment_links.create(
  title: "Invoice #1042",
  amount: 25.00,
  currency: "USD",
  is_fixed_amount: true
)

puts payment_link.slug        # => "abc123"
puts payment_link.is_active   # => true
```

`Asher::Client.new` accepts:

| kwarg | default | description |
|---|---|---|
| `api_key:` | — (required) | Your secret key, `sk_test_...` or `sk_live_...`. Which environment you operate in is determined entirely by the key — there's no separate mode flag. |
| `base_url:` | `https://api.asher.cash` | Override the API host, e.g. for testing against a local/staging backend. |
| `max_retries:` | `2` | Max retry attempts for network errors / `429` / `5xx`, on top of the first attempt. |
| `timeout:` | `30` | Per-request open/read timeout, in seconds. |

The client exposes one resource object per API area:

```ruby
client.payment_links
client.invoices
client.transactions
client.customers
```

## Method reference

All `list` methods take `page:`/`limit:` plus any documented filters, and return an
`Asher::ListObject` (`#data` — an array of typed items, `#total` — the grand total
matching the query across all pages; it's also `Enumerable`, so `.each`/`.map`/etc.
work directly on it).

Every `create`/`send`-style (`POST`) method also accepts an `idempotency_key:` kwarg
(see [Idempotency](#idempotency) below).

| Resource | Method | HTTP | Notes |
|---|---|---|---|
| `payment_links` | `list(page:, limit:)` | `GET /v1/payment-links` | Returns `ListObject` of `Types::PaymentLink` |
| `payment_links` | `list_auto_paging(limit:)` | — | `Enumerator` walking every page |
| `payment_links` | `create(title:, amount:, ...)` | `POST /v1/payment-links` | Returns `Types::PaymentLink` |
| `payment_links` | `update(id, title:, ...)` | `PUT /v1/payment-links/{id}` | Returns `Types::PaymentLink`. Fields left out are cleared |
| `payment_links` | `deactivate(id)` | `PUT /v1/payment-links/{id}/deactivate` | Returns `Types::ActionResult` |
| `invoices` | `list(page:, limit:, status:)` | `GET /v1/invoices` | Returns `ListObject` of `Types::Invoice` |
| `invoices` | `list_auto_paging(limit:, status:)` | — | `Enumerator` walking every page |
| `invoices` | `create(customer_name:, amount:, ...)` | `POST /v1/invoices` | Returns `Types::Invoice` |
| `invoices` | `update(id, customer_name:, amount:, ...)` | `PUT /v1/invoices/{id}` | Only `DRAFT` invoices are editable — the server 400s otherwise |
| `invoices` | `send_invoice(id)` | `POST /v1/invoices/{id}/send` | Returns `Types::ActionResult`. Named `send_invoice`, not `send`, so it doesn't shadow `Object#send` |
| `transactions` | `list(page:, limit:, status:, search:, date_from:, date_to:)` | `GET /v1/transactions` | Returns `ListObject` of `Types::Transaction`. Read-only — no create |
| `transactions` | `list_auto_paging(...)` | — | `Enumerator` walking every page |
| `transactions` | `export(status:, search:, date_from:, date_to:)` | `GET /v1/transactions/export` | Returns the raw CSV response body as a `String` (not the JSON envelope) |
| `customers` | `list(page:, limit:, search:)` | `GET /v1/customers` | Returns `ListObject` of `Types::Customer` |
| `customers` | `list_auto_paging(limit:, search:)` | — | `Enumerator` walking every page |
| `customers` | `create(email:, name:, phone:, notes:)` | `POST /v1/customers` | Returns `Types::Customer` |
| `customers` | `update(id, email:, name:, phone:, notes:)` | `PUT /v1/customers/{id}` | Returns `Types::Customer`. Fields left out are cleared |

`payment_links.update` and `customers.update` replace the record: any field you leave out is
cleared, so pass the current value of everything you want to keep. The one exception
is a payment link's `product_id`, which stays as it is when you leave it out (`0` goes
back to your default product). A link's amount, asset and currency can't be changed
after it is created.

```ruby
client.customers.update(
  customer.id,
  email: customer.email,
  name: customer.name,
  phone: "+2348012345678",
  notes: customer.notes
)
```

### Auto-pagination

Every resource has a `list_auto_paging` method returning a lazy `Enumerator` that
transparently walks pages (incrementing `page` until an empty page comes back), so
you don't have to manage `page`/`total` bookkeeping yourself:

```ruby
client.customers.list_auto_paging(search: "lagos").each do |customer|
  puts customer.email
end

# Enumerator methods work naturally — .lazy, .first(n), .take, etc.
top_5 = client.transactions.list_auto_paging(status: "COMPLETED").first(5)
```

### Filtering and listing a single page

```ruby
page = client.invoices.list(page: 2, limit: 50, status: "SENT")
page.data   # => Array<Asher::Types::Invoice>
page.total  # => grand total matching the filter, across all pages
```

### Exporting transactions to CSV

```ruby
csv_bytes = client.transactions.export(date_from: "2026-06-01", date_to: "2026-06-30")
File.write("transactions.csv", csv_bytes)
```

## Idempotency

Every mutating (`POST`) method — `payment_links.create`, `invoices.create`,
`invoices.send_invoice`, `customers.create` — automatically generates a UUID v4 for
the `Idempotency-Key` header if you don't supply one. Asher caches the first response
for a given key for 24h (scoped per API key) and replays it verbatim on retry,
including cached error responses — this is what makes it safe for the SDK to
auto-retry POSTs on network failures.

Pass your own key to control idempotency across separate SDK calls (e.g. if you're
retrying a logical operation from your own job queue and want the *same* key reused
across attempts):

```ruby
client.invoices.create(
  customer_name: "Aisha Bello",
  amount: 100.0,
  idempotency_key: "invoice-for-order-#{order.id}"
)
```

## Retries

The client automatically retries on:

- network/connection errors (timeouts, connection reset, DNS failure, etc.)
- HTTP `429`
- HTTP `500`, `502`, `503`, `504`

It does **not** retry other `4xx` statuses (`400`, `401`, `403`, `404`, `422`) — those
indicate a request that won't succeed by retrying as-is.

Backoff is exponential with jitter: ~0.5s, doubling each attempt, capped around 8s,
plus up to 25% random jitter to avoid thundering-herd retries. On a `429`, the
server's `retry_after` value (from the response body, falling back to the
`Retry-After` header) is used instead of the computed backoff, when present.

`max_retries` (default `2`, so 3 attempts total) is configurable on the client:

```ruby
client = Asher::Client.new(api_key: ENV.fetch("ASHER_SECRET_KEY"), max_retries: 5)
```

After retries are exhausted, a network-level failure raises
`Asher::Errors::ConnectionError`; an HTTP-level failure raises the matching typed
error below.

## Errors

All SDK errors inherit from `Asher::Errors::AsherError < StandardError`, which
exposes:

- `message` — the built-in exception message (the server's `message`, when available)
- `status_code` — the HTTP status code, or `nil` for connection-level failures
- `body` — the raw parsed JSON response body (a `Hash`), or `nil`

| Class | HTTP status | Notes |
|---|---|---|
| `Asher::Errors::AuthenticationError` | 401 | Missing/invalid API key |
| `Asher::Errors::PermissionError` | 403 | Key lacks the required scope |
| `Asher::Errors::NotFoundError` | 404 | |
| `Asher::Errors::InvalidRequestError` | 400 / 422 | Server messages are generic, not field-level |
| `Asher::Errors::RateLimitError` | 429 | Also exposes `retry_after` (seconds, may be `nil`) |
| `Asher::Errors::ApiError` | any other non-2xx | |
| `Asher::Errors::ConnectionError` | — | Network failure, after retries are exhausted |
| `Asher::Errors::SignatureVerificationError` | — | Raised only by `Asher::Webhook.construct_event` |

```ruby
begin
  client.payment_links.create(title: "Test", currency: "USD")
rescue Asher::Errors::InvalidRequestError => e
  puts "Bad request: #{e.message}"
rescue Asher::Errors::RateLimitError => e
  puts "Rate limited, retry after #{e.retry_after}s"
rescue Asher::Errors::AsherError => e
  puts "Asher API error (#{e.status_code}): #{e.message}"
end
```

## Webhook signature verification

Asher signs webhook POST bodies with an `Asher-Signature` header:

```
Asher-Signature: t=1699999999,v1=<hex-encoded-hmac-sha256>
```

`Asher::Webhook.construct_event` verifies this (HMAC-SHA256 over
`"{timestamp}.{raw_body}"`, constant-time comparison, and a timestamp tolerance
check to guard against replay) and returns a parsed `Asher::Types::Event`. It raises
`Asher::Errors::SignatureVerificationError` on any failure — a bad header format, a
signature mismatch, or an expired timestamp — with a message saying which.

```ruby
event = Asher::Webhook.construct_event(
  payload: raw_request_body,          # exact raw bytes — see note below
  sig_header: request.headers["Asher-Signature"],
  secret: ENV.fetch("ASHER_WEBHOOK_SECRET"),
  tolerance: 300                      # optional, defaults to 300 seconds
)

case event.type
when "payment.succeeded"
  handle_payment_succeeded(event.data)
when "invoice.paid"
  handle_invoice_paid(event.data)
when "payment.failed"
  handle_payment_failed(event.data)
when "ping"
  # event.data => {"message" => "This is a test event from Asher."}
end
```

`event.data` is a plain `Hash` with string keys (its shape varies by `event.type`),
containing fields like `transaction_id`, `status`, `amount`, `amount_usd`,
`local_currency`, `asset_symbol`, `network`, `tx_hash`, `customer_email`,
`payment_link_id`, `invoice_id`, `invoice_number`, and `created_at` for payment/invoice
events, or just `message` for `ping`.

### Important: verification needs the *raw* request body

Signature verification hashes the exact raw bytes of the request body. If you
re-serialize a parsed JSON object before hashing it, field ordering/formatting can
differ from what Asher signed and verification will fail — you must pass the raw
body string, not `params` or `JSON.generate(params)`.

**In Rails, this means bypassing the framework's automatic JSON parameter
parsing for your webhook route.** By the time a standard Rails controller action
runs, `request.body` has usually already been read and Rails has parsed it into
`params` — reading `request.body.read` again may return an empty string. Use
`request.raw_post`, which Rails buffers precisely so you can read the raw body
even after parameter parsing:

```ruby
# config/routes.rb
post "/webhooks/asher", to: "webhooks#asher"
```

```ruby
# app/controllers/webhooks_controller.rb
class WebhooksController < ActionController::Base
  # Skip CSRF protection for this route — it's an external webhook, not a
  # browser form submission, and has no session/CSRF token to check.
  skip_before_action :verify_authenticity_token, only: [:asher]

  def asher
    event = Asher::Webhook.construct_event(
      payload: request.raw_post,
      sig_header: request.headers["Asher-Signature"],
      secret: Rails.application.credentials.asher_webhook_secret
    )

    case event.type
    when "payment.succeeded"
      Order.find_by(payment_link_id: event.data["payment_link_id"])&.mark_paid!
    end

    head :ok
  rescue Asher::Errors::SignatureVerificationError => e
    Rails.logger.warn("Asher webhook signature verification failed: #{e.message}")
    head :bad_request
  end
end
```

If you're on a plain Rack app (Sinatra, Roda, etc.) instead of Rails, use
`request.body.read` directly — just make sure nothing upstream (middleware, a
different action) has already consumed that IO stream.

## Development

```
$ bundle install
$ bundle exec rspec
```

## License

The gem is available as open source under the terms of the [MIT License](LICENSE.txt).
