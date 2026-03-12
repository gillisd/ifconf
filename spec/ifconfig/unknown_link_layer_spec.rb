# frozen_string_literal: true

RSpec.describe Ifconfig::UnknownLinkLayer do
  subject(:ll) { described_class.new }

  it { expect(ll).to have_attributes(encapsulation: :unknown, hardware_addr: nil, tx_queue_len: nil) }
  it { expect(ll).to be_frozen }
end
