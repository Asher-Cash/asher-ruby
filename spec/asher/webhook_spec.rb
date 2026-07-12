# frozen_string_literal: true

RSpec.describe Asher::Webhook do
  let(:secret) { "whsec_test_secret" }
  let(:payload) do
    JSON.generate(
      id: "evt_123",
      type: "payment.succeeded",
      created: 1_699_999_999,
      data: {
        transaction_id: 123,
        status: "COMPLETED",
        amount: 25.0,
        amount_usd: 25.0,
        local_amount: nil,
        local_currency: "NGN",
        asset_symbol: "USDC",
        network: "SOL",
        tx_hash: "abc123",
        customer_email: "buyer@example.com",
        payment_link_id: 5,
        invoice_id: nil,
        invoice_number: nil,
        created_at: "2026-07-12T10:00:00Z"
      }
    )
  end

  def signature_header_for(payload, timestamp, secret)
    signed_payload = "#{timestamp}.#{payload}"
    signature = OpenSSL::HMAC.hexdigest("SHA256", secret, signed_payload)
    "t=#{timestamp},v1=#{signature}"
  end

  describe ".construct_event" do
    it "returns a typed Event when the signature is valid" do
      header = signature_header_for(payload, Time.now.to_i, secret)

      event = described_class.construct_event(payload: payload, sig_header: header, secret: secret)

      expect(event).to be_a(Asher::Types::Event)
      expect(event.id).to eq("evt_123")
      expect(event.type).to eq("payment.succeeded")
      expect(event.created).to eq(1_699_999_999)
      expect(event.data["transaction_id"]).to eq(123)
      expect(event.data["customer_email"]).to eq("buyer@example.com")
      expect(event.data["local_amount"]).to be_nil
    end

    it "parses a ping event" do
      ping_payload = JSON.generate(id: "evt_ping", type: "ping", created: 1_699_999_999,
                                   data: { message: "This is a test event from Asher." })
      header = signature_header_for(ping_payload, Time.now.to_i, secret)

      event = described_class.construct_event(payload: ping_payload, sig_header: header, secret: secret)

      expect(event.type).to eq("ping")
      expect(event.data["message"]).to eq("This is a test event from Asher.")
    end

    it "raises SignatureVerificationError when the signature does not match" do
      header = "t=#{Time.now.to_i},v1=#{'0' * 64}"

      expect do
        described_class.construct_event(payload: payload, sig_header: header, secret: secret)
      end.to raise_error(Asher::Errors::SignatureVerificationError, /signature mismatch/i)
    end

    it "raises SignatureVerificationError when signed with the wrong secret" do
      header = signature_header_for(payload, Time.now.to_i, "whsec_wrong_secret")

      expect do
        described_class.construct_event(payload: payload, sig_header: header, secret: secret)
      end.to raise_error(Asher::Errors::SignatureVerificationError, /signature mismatch/i)
    end

    it "raises SignatureVerificationError when the timestamp is outside the tolerance window" do
      old_timestamp = Time.now.to_i - 1000
      header = signature_header_for(payload, old_timestamp, secret)

      expect do
        described_class.construct_event(payload: payload, sig_header: header, secret: secret, tolerance: 300)
      end.to raise_error(Asher::Errors::SignatureVerificationError, /tolerance/i)
    end

    it "accepts a custom tolerance" do
      old_timestamp = Time.now.to_i - 1000
      header = signature_header_for(payload, old_timestamp, secret)

      event = described_class.construct_event(payload: payload, sig_header: header, secret: secret, tolerance: 3600)

      expect(event.id).to eq("evt_123")
    end

    it "raises SignatureVerificationError when the header is missing" do
      expect do
        described_class.construct_event(payload: payload, sig_header: nil, secret: secret)
      end.to raise_error(Asher::Errors::SignatureVerificationError, /missing/i)
    end

    it "raises SignatureVerificationError when the header is malformed" do
      expect do
        described_class.construct_event(payload: payload, sig_header: "not-a-valid-header", secret: secret)
      end.to raise_error(Asher::Errors::SignatureVerificationError, /unable to extract/i)
    end

    it "is a distinct subclass of the base SDK error" do
      expect(Asher::Errors::SignatureVerificationError.ancestors).to include(Asher::Errors::AsherError, StandardError)
    end
  end
end
