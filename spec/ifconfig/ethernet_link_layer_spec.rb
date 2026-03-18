# frozen_string_literal: true

RSpec.describe Ifconfig::EthernetLinkLayer do
  let(:mac) { Ifconfig::MacAddress.parse("08:00:27:4e:66:a1") }
  subject(:ll) { described_class.new(hardware_addr: mac, tx_queue_len: 1000) }

  it { expect(ll).to have_attributes(encapsulation: :ethernet, tx_queue_len: 1000) }
  it { expect(ll.hardware_addr).to eq(mac) }
  it { expect(ll).to be_frozen }

  it "requires hardware_addr" do
    expect { described_class.new(hardware_addr: nil, tx_queue_len: 1000) }
      .to raise_error(Ifconfig::Error)
  end
end
