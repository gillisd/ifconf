# frozen_string_literal: true

RSpec.describe Ifconfig::Parsers::HeaderLineParser do
  describe ".parse" do
    it "parses eth0 header" do
      name, flags = described_class.parse("eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500")
      expect(name).to eq("eth0")
      expect(flags.raw_value).to eq(4163)
      expect(flags.flags).to eq(Set[:up, :broadcast, :running, :multicast])
      expect(flags.mtu).to eq(1500)
    end

    it "parses lo header" do
      name, flags = described_class.parse("lo: flags=73<UP,LOOPBACK,RUNNING>  mtu 65536")
      expect(name).to eq("lo")
      expect(flags.raw_value).to eq(73)
      expect(flags.flags).to eq(Set[:up, :loopback, :running])
      expect(flags.mtu).to eq(65_536)
    end

    it "parses enp0s8 header" do
      name, flags = described_class.parse("enp0s8: flags=4098<BROADCAST,MULTICAST>  mtu 1500")
      expect(name).to eq("enp0s8")
      expect(flags.flags).to eq(Set[:broadcast, :multicast])
    end

    it "handles sub-interface name br0:1" do
      name, _flags = described_class.parse("br0:1: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500")
      expect(name).to eq("br0:1")
    end

    it "handles trailing newline" do
      name, flags = described_class.parse("eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500\n")
      expect(name).to eq("eth0")
      expect(flags.mtu).to eq(1500)
    end

    it "handles empty angle brackets" do
      name, flags = described_class.parse("eth0: flags=4163<>  mtu 1500")
      expect(name).to eq("eth0")
      expect(flags.flags).to be_empty
      expect(flags.mtu).to eq(1500)
    end
  end

  describe "error cases" do
    it "raises for garbage line" do
      expect {
        described_class.parse("garbage line with no structure")
      }.to raise_error(Ifconfig::MalformedBlockError) { |e|
        expect(e.raw_text).to eq("garbage line with no structure")
        expect(e.message).to eq("no flags= pattern found in header line")
      }
    end

    it "raises for missing mtu" do
      expect {
        described_class.parse("eth0: flags=4163<UP,RUNNING>")
      }.to raise_error(Ifconfig::MalformedBlockError) { |e|
        expect(e.message).to eq("no mtu value found in header line")
      }
    end

    it "raises for empty string" do
      expect {
        described_class.parse("")
      }.to raise_error(Ifconfig::MalformedBlockError)
    end
  end
end
