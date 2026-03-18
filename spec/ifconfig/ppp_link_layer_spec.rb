# frozen_string_literal: true

RSpec.describe Ifconfig::PppLinkLayer do
  subject(:ll) { described_class.new }

  it { expect(ll).to have_attributes(encapsulation: :ppp, hardware_addr: nil, tx_queue_len: nil) }
  it { expect(ll).to be_frozen }
end
