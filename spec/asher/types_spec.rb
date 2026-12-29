# frozen_string_literal: true

RSpec.describe Asher::Types::Transaction do
  it "reads the fee breakdown and conversion fields" do
    tx = described_class.new(
      "id" => 1, "received_amount" => 1.5, "conversion_ngn" => 1450.0,
      "fees" => { "fee_bearer" => "customer", "vat_amount" => 1.13, "merchant_settlement" => 1000 }
    )

    expect(tx.received_amount).to eq(1.5)
    expect(tx.conversion_ngn).to eq(1450.0)
    expect(tx.fees.fee_bearer).to eq("customer")
    expect(tx.fees.vat_amount).to eq(1.13)
    expect(tx.fees.merchant_settlement).to eq(1000)
  end

  it "has no fee breakdown on older payments" do
    expect(described_class.new("id" => 1, "fees" => nil).fees).to be_nil
  end
end
