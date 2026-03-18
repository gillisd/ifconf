# frozen_string_literal: true

RSpec.describe Ifconfig::TunnelLinkLayer do
  subject(:ll) { described_class.new }

  it { expect(ll).to have_attributes(encapsulation: :tunnel, hardware_addr: nil, tx_queue_len: nil) }
  it { expect(ll).to be_frozen }
end
