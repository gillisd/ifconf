# frozen_string_literal: true

RSpec.describe Ifconfig::Parsers::Ipv4LineParser do
  let(:splitter) { Ifconfig::Parsers::RawTextSplitter }

  describe ".parse" do
    it "parses eth0 block" do
      block = splitter.split(Fixtures::ETH0_BLOCK).first
      config = described_class.parse(block)
      expect(config.address).to eq(Network::IP.new("192.168.1.42"))
      expect(config).to have_attributes(prefix_length: 24)
      expect(config.broadcast).to eq(Network::IP.new("192.168.1.255"))
    end

    it "parses lo block" do
      block = splitter.split(Fixtures::LO_BLOCK).first
      config = described_class.parse(block)
      expect(config.address).to eq(Network::IP.new("127.0.0.1"))
      expect(config).to have_attributes(prefix_length: 8)
      expect(config.broadcast).to be_nil
    end

    it "returns nil for down_block (no inet line)" do
      block = splitter.split(Fixtures::DOWN_BLOCK).first
      expect(described_class.parse(block)).to be_nil
    end

    it "raises when inet has no netmask" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        inet 192.168.1.42  broadcast 192.168.1.255\n        RX packets 0  bytes 0 (0.0 B)\n        RX errors 0  dropped 0  overruns 0  frame 0\n        TX packets 0  bytes 0 (0.0 B)\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      expect {
        described_class.parse(block)
      }.to raise_error(Ifconfig::MalformedBlockError) { |e|
        expect(e.message).to eq("no netmask found in inet line")
      }
    end

    it "raises MalformedBlockError when address is invalid IP" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        inet not-an-ip  netmask 255.255.255.0\n        RX packets 0  bytes 0 (0.0 B)\n        RX errors 0  dropped 0  overruns 0  frame 0\n        TX packets 0  bytes 0 (0.0 B)\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      expect {
        described_class.parse(block)
      }.to raise_error(Ifconfig::MalformedBlockError)
    end

    it "handles inet with netmask but no broadcast" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        inet 10.0.0.1  netmask 255.255.255.0\n        RX packets 0  bytes 0 (0.0 B)\n        RX errors 0  dropped 0  overruns 0  frame 0\n        TX packets 0  bytes 0 (0.0 B)\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      config = described_class.parse(block)
      expect(config.address).to eq(Network::IP.new("10.0.0.1"))
      expect(config).to have_attributes(prefix_length: 24)
      expect(config.broadcast).to be_nil
    end

    it "parses macOS hex netmask" do
      raw = "en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500\n\tether 88:66:5a:12:34:56\n\tinet 192.168.1.5 netmask 0xffffff00 broadcast 192.168.1.255"
      block = splitter.split(raw).first
      config = described_class.parse(block)
      expect(config.address).to eq(Network::IP.new("192.168.1.5"))
      expect(config).to have_attributes(prefix_length: 24)
      expect(config.broadcast).to eq(Network::IP.new("192.168.1.255"))
    end

    it "parses macOS loopback hex netmask" do
      raw = "lo0: flags=8049<UP,LOOPBACK,RUNNING,MULTICAST> mtu 16384\n\tinet 127.0.0.1 netmask 0xff000000"
      block = splitter.split(raw).first
      config = described_class.parse(block)
      expect(config.address).to eq(Network::IP.new("127.0.0.1"))
      expect(config).to have_attributes(prefix_length: 8)
    end

    it "uses only first inet line when two present" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        inet 192.168.1.42  netmask 255.255.255.0  broadcast 192.168.1.255\n        inet 10.0.0.1  netmask 255.0.0.0\n        RX packets 0  bytes 0 (0.0 B)\n        RX errors 0  dropped 0  overruns 0  frame 0\n        TX packets 0  bytes 0 (0.0 B)\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      config = described_class.parse(block)
      expect(config.address).to eq(Network::IP.new("192.168.1.42"))
    end
  end
end
