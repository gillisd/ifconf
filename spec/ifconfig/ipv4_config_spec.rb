# frozen_string_literal: true

RSpec.describe Ifconfig::Ipv4Config do
  let(:ip_42) { Ronin::Support::Network::IP.new("192.168.1.42") }
  let(:ip_bcast) { Ronin::Support::Network::IP.new("192.168.1.255") }
  let(:config) { described_class.build(addr: "192.168.1.42", prefix: 24, bcast: "192.168.1.255") }

  describe ".build" do
    it "stores address, prefix, and broadcast" do
      expect(config).to have_attributes(prefix_length: 24)
      expect(config).to be_present
      expect(config.address).to be_a(Ronin::Support::Network::IP).and eq(ip_42)
      expect(config.broadcast).to be_a(Ronin::Support::Network::IP).and eq(ip_bcast)
    end

    it "allows nil broadcast" do
      c = described_class.build(addr: "192.168.1.42", prefix: 24)
      expect(c.broadcast).to be_nil
    end

    it "builds loopback config" do
      c = described_class.build(addr: "127.0.0.1", prefix: 8)
      expect(c.address).to eq(Ronin::Support::Network::IP.new("127.0.0.1"))
      expect(c).to have_attributes(prefix_length: 8)
    end
  end

  describe "#network_address" do
    it "returns the network base address" do
      expect(config.network_address).to eq(Ronin::Support::Network::IP.new("192.168.1.0"))
    end
  end

  describe "#broadcast_address" do
    it "returns the broadcast address" do
      expect(config.broadcast_address).to eq(ip_bcast)
    end
  end

  describe "#includes_ip?" do
    it { expect(config.includes_ip?("192.168.1.1")).to be true }
    it { expect(config.includes_ip?("192.168.1.254")).to be true }
    it { expect(config.includes_ip?("192.168.2.1")).to be false }
    it { expect(config.includes_ip?("10.0.0.1")).to be false }
  end

  describe "#host_count" do
    it "returns 254 usable hosts for /24" do
      expect(config.host_count).to eq(254)
    end
  end

  describe "#to_cidr_string" do
    it { expect(config.to_cidr_string).to eq("192.168.1.42/24") }
  end

  describe "equality" do
    it "equals same addr+prefix+bcast" do
      other = described_class.build(addr: "192.168.1.42", prefix: 24, bcast: "192.168.1.255")
      expect(config).to eq(other)
    end

    it "not equal for different addr" do
      other = described_class.build(addr: "10.0.0.1", prefix: 24)
      expect(config).not_to eq(other)
    end
  end

  it { expect(config).to be_frozen }
end
