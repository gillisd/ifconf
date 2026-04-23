RSpec.describe Ifconf::Parsers::Ipv4Line do
  describe "macOS hex netmask" do
    subject { described_class.new("\tinet 192.168.1.5 netmask 0xffffff00 broadcast 192.168.1.255") }

    it "parses the address" do
      expect(subject.address).to eq("192.168.1.5")
    end

    it "preserves the raw hex netmask" do
      expect(subject.netmask).to eq("0xffffff00")
    end

    it "derives the prefix length from the hex netmask" do
      expect(subject.prefix).to eq(24)
    end

    it "parses the broadcast address" do
      expect(subject.broadcast).to eq("192.168.1.255")
    end
  end

  describe "macOS loopback hex netmask" do
    subject { described_class.new("\tinet 127.0.0.1 netmask 0xff000000") }

    it "parses the loopback address" do
      expect(subject.address).to eq("127.0.0.1")
    end

    it "preserves the raw hex netmask" do
      expect(subject.netmask).to eq("0xff000000")
    end

    it "derives a /8 prefix from the hex netmask" do
      expect(subject.prefix).to eq(8)
    end

    it "has no broadcast when unspecified" do
      expect(subject.broadcast).to be_nil
    end
  end
end
