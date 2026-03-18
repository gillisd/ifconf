# frozen_string_literal: true

RSpec.describe Ifconfig::LoopbackLinkLayer do
  subject(:ll) { described_class.new(tx_queue_len: 1000) }

  it { expect(ll).to have_attributes(encapsulation: :loopback, hardware_addr: nil, tx_queue_len: 1000) }
  it { expect(ll).to be_frozen }

  it "rejects hardware_addr" do
    mac = Ifconfig::MacAddress.parse("08:00:27:4e:66:a1")
    expect { described_class.new(hardware_addr: mac, tx_queue_len: 1000) }
      .to raise_error(Ifconfig::Error)
  end
end
