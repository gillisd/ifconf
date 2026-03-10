# frozen_string_literal: true

RSpec.describe Ifconfig::IpAddress do
  describe ".parse" do
    it "parses IPv4 address" do
      ip = described_class.parse("192.168.1.42")
      expect(ip.address).to eq("192.168.1.42")
      expect(ip.version).to eq(:v4)
    end

    it "parses IPv6 address" do
      ip = described_class.parse("fe80::a00:27ff:fe4e:66a1")
      expect(ip.address).to eq("fe80::a00:27ff:fe4e:66a1")
      expect(ip.version).to eq(:v6)
    end

    it "strips interface suffix from IPv6" do
      ip = described_class.parse("fe80::1%eth0")
      expect(ip.address).to eq("fe80::1")
      expect(ip.version).to eq(:v6)
    end

    it "raises InvalidIpAddress for invalid input" do
      expect { described_class.parse("999.999.999.999") }.to raise_error(
        Ifconfig::InvalidIpAddress
      ) { |e|
        expect(e.raw_value).to eq("999.999.999.999")
        expect(e.message).to eq("invalid IP address: 999.999.999.999")
      }
    end

    it "raises for empty string" do
      expect { described_class.parse("") }.to raise_error(Ifconfig::InvalidIpAddress)
    end
  end

  describe ".valid?" do
    it "returns true for valid IPv4" do
      expect(described_class.valid?("192.168.1.42")).to be true
    end

    it "returns true for ::1" do
      expect(described_class.valid?("::1")).to be true
    end

    it "returns true for 2001:db8::1" do
      expect(described_class.valid?("2001:db8::1")).to be true
    end

    it "returns false for 999.999.999.999" do
      expect(described_class.valid?("999.999.999.999")).to be false
    end

    it "returns false for not-an-ip" do
      expect(described_class.valid?("not-an-ip")).to be false
    end

    it "returns false for empty string" do
      expect(described_class.valid?("")).to be false
    end
  end

  describe "predicates" do
    it "127.0.0.1 is loopback" do
      expect(described_class.parse("127.0.0.1")).to be_loopback
    end

    it "192.168.1.42 is not loopback" do
      expect(described_class.parse("192.168.1.42")).not_to be_loopback
    end

    it "::1 is loopback" do
      expect(described_class.parse("::1")).to be_loopback
    end

    it "192.168.1.42 is private" do
      expect(described_class.parse("192.168.1.42")).to be_private
    end

    it "8.8.8.8 is not private" do
      expect(described_class.parse("8.8.8.8")).not_to be_private
    end

    it "fe80::1 is link-local" do
      expect(described_class.parse("fe80::1")).to be_link_local
    end

    it "2001:db8::1 is not link-local" do
      expect(described_class.parse("2001:db8::1")).not_to be_link_local
    end
  end

  describe "equality" do
    it "equal for same address" do
      a = described_class.parse("192.168.1.42")
      b = described_class.parse("192.168.1.42")
      expect(a).to eq(b)
    end

    it "not equal for different addresses" do
      a = described_class.parse("192.168.1.42")
      b = described_class.parse("10.0.0.1")
      expect(a).not_to eq(b)
    end

    it "::1 equals ::1 with same hash" do
      a = described_class.parse("::1")
      b = described_class.parse("::1")
      expect(a).to eq(b)
      expect(a.hash).to eq(b.hash)
    end
  end

  it "is frozen after construction" do
    ip = described_class.parse("192.168.1.42")
    expect(ip).to be_frozen
  end
end
