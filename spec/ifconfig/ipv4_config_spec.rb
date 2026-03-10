# frozen_string_literal: true

RSpec.describe Ifconfig::Ipv4Config do
  let(:config) { described_class.build(addr: "192.168.1.42", mask: "255.255.255.0", bcast: "192.168.1.255") }

  describe ".build" do
    it "stores address, netmask, broadcast" do
      expect(config.address.address).to eq("192.168.1.42")
      expect(config.netmask.prefix_length).to eq(24)
      expect(config.broadcast.address).to eq("192.168.1.255")
    end

    it "allows nil broadcast" do
      c = described_class.build(addr: "192.168.1.42", mask: "255.255.255.0")
      expect(c.broadcast).to be_nil
    end

    it "raises for v6 address with v4 mask" do
      expect {
        described_class.build(addr: "::1", mask: "255.0.0.0")
      }.to raise_error(Ifconfig::Error)
    end
  end

  describe "#network_address" do
    it "returns 192.168.1.0" do
      expect(config.network_address.address).to eq("192.168.1.0")
    end
  end

  describe "#broadcast_address" do
    it "returns 192.168.1.255" do
      expect(config.broadcast_address.address).to eq("192.168.1.255")
    end
  end

  describe "#includes_ip?" do
    it "includes 192.168.1.1" do
      expect(config.includes_ip?("192.168.1.1")).to be true
    end

    it "includes 192.168.1.254" do
      expect(config.includes_ip?("192.168.1.254")).to be true
    end

    it "does not include 192.168.2.1" do
      expect(config.includes_ip?("192.168.2.1")).to be false
    end

    it "does not include 10.0.0.1" do
      expect(config.includes_ip?("10.0.0.1")).to be false
    end
  end

  describe "#host_count" do
    it "returns 256" do
      expect(config.host_count).to eq(256)
    end
  end

  describe "#to_cidr_string" do
    it "returns 192.168.1.42/24" do
      expect(config.to_cidr_string).to eq("192.168.1.42/24")
    end
  end

  describe "equality" do
    it "equals same addr+mask+bcast" do
      other = described_class.build(addr: "192.168.1.42", mask: "255.255.255.0", bcast: "192.168.1.255")
      expect(config).to eq(other)
    end

    it "not equal for different addr" do
      other = described_class.build(addr: "10.0.0.1", mask: "255.255.255.0")
      expect(config).not_to eq(other)
    end
  end

  it "is frozen after construction" do
    expect(config).to be_frozen
  end
end
