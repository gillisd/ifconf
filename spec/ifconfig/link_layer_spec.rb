# frozen_string_literal: true

RSpec.describe Ifconfig::LinkLayer do
  describe ".parse" do
    it "parses Ethernet with MAC" do
      ll = described_class.parse("Ethernet", "08:00:27:4e:66:a1", 1000)
      expect(ll.encapsulation).to eq(:ethernet)
      expect(ll.hardware_addr.octets).to eq("08:00:27:4e:66:a1")
      expect(ll.tx_queue_len).to eq(1000)
    end

    it "parses Local Loopback without MAC" do
      ll = described_class.parse("Local Loopback", nil, 1000)
      expect(ll.encapsulation).to eq(:loopback)
      expect(ll.hardware_addr).to be_nil
    end

    it "parses IPIP Tunnel" do
      ll = described_class.parse("IPIP Tunnel", nil, nil)
      expect(ll.encapsulation).to eq(:tunnel)
      expect(ll.tx_queue_len).to be_nil
    end

    it "parses unknown encapsulation" do
      ll = described_class.parse("SomeNewEncap", nil, nil)
      expect(ll.encapsulation).to eq(:unknown)
    end
  end

  describe "predicates" do
    it "ethernet predicates" do
      ll = described_class.parse("Ethernet", "08:00:27:4e:66:a1", 1000)
      expect(ll).to be_ethernet
      expect(ll).not_to be_loopback
      expect(ll).to have_hardware_addr
    end

    it "loopback predicates" do
      ll = described_class.parse("Local Loopback", nil, 1000)
      expect(ll).to be_loopback
      expect(ll).not_to be_ethernet
      expect(ll).not_to have_hardware_addr
    end

    it "tunnel predicate" do
      ll = described_class.parse("IPIP Tunnel", nil, nil)
      expect(ll).to be_tunnel
    end
  end

  describe "invariants" do
    it "raises for loopback with MAC" do
      expect {
        described_class.new(:loopback, Ifconfig::MacAddress.parse("08:00:27:4e:66:a1"), nil)
      }.to raise_error(Ifconfig::Error)
    end

    it "raises for ethernet without MAC" do
      expect {
        described_class.new(:ethernet, nil, nil)
      }.to raise_error(Ifconfig::Error)
    end
  end

  it "is frozen after construction" do
    ll = described_class.parse("Ethernet", "08:00:27:4e:66:a1", 1000)
    expect(ll).to be_frozen
  end
end
