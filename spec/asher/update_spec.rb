# frozen_string_literal: true

RSpec.describe "Updates" do
  let(:client) { Asher::Client.new(api_key: "sk_test_x") }
  let(:sent) { [] }

  before do
    response = Net::HTTPOK.new("1.1", "200", "OK")
    body = { customer: { id: 7 }, payment_link: { id: 9 } }.to_json
    allow(response).to receive(:body).and_return(body)
    allow_any_instance_of(Net::HTTP).to receive(:request) do |_http, request|
      sent << request
      response
    end
  end

  it "updates a customer, sending only the given fields" do
    customer = client.customers.update(7, email: "ada@example.com", phone: "+2348012345678")

    expect(customer.id).to eq(7)
    expect(sent.first).to have_attributes(method: "PUT", path: "/v1/customers/7")
    expect(sent.first["Idempotency-Key"]).to be_nil
    expect(JSON.parse(sent.first.body)).to eq("email" => "ada@example.com", "phone" => "+2348012345678")
  end

  it "updates a payment link, sending only the given fields" do
    link = client.payment_links.update(9, title: "Hoodie", product_id: 0)

    expect(link.id).to eq(9)
    expect(sent.first).to have_attributes(method: "PUT", path: "/v1/payment-links/9")
    expect(sent.first["Idempotency-Key"]).to be_nil
    expect(JSON.parse(sent.first.body)).to eq("title" => "Hoodie", "product_id" => 0)
  end
end
