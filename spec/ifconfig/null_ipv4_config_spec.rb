# frozen_string_literal: true

RSpec.describe Ifconfig::NullIpv4Config do
  subject(:config) { described_class.new }

  describe "null behavior" do
    it { expect(config.address).to be_nil }
    it { expect(config.broadcast).to be_nil }
    it { expect(config.prefix_length).to be_nil }
    it { expect(config.network_address).to be_nil }
    it { expect(config.broadcast_address).to be_nil }
    it { expect(config.host_range).to be_nil }
    it { expect(config.includes_ip?("192.168.1.1")).to be false }
    it { expect(config.host_count).to eq(0) }
    it { expect(config.to_cidr_string).to be_nil }
    it { expect(config).not_to be_present }
  end

  it { expect(config).to be_frozen }
end
