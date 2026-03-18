# frozen_string_literal: true

RSpec.describe Ifconfig::Parsers::Ipv6LineParser do
  let(:splitter) { Ifconfig::Parsers::RawTextSplitter }

  describe ".parse" do
    it "parses eth0 block (2 inet6 lines)" do
      block = splitter.split(Fixtures::ETH0_BLOCK).first
      configs = described_class.parse(block)
      expect(configs.length).to eq(2)
      expect(configs[0].address).to eq(Network::IP.new("fe80::a00:27ff:fe4e:66a1"))
      expect(configs[0].prefix_length).to eq(64)
      expect(configs[0].scope).to eq(:link)
      expect(configs[1].address).to eq(Network::IP.new("2001:db8::1"))
      expect(configs[1].prefix_length).to eq(64)
      expect(configs[1].scope).to eq(:global)
    end

    it "parses lo block (1 inet6 line)" do
      block = splitter.split(Fixtures::LO_BLOCK).first
      configs = described_class.parse(block)
      expect(configs.length).to eq(1)
      expect(configs[0].address).to eq(Network::IP.new("::1"))
      expect(configs[0].prefix_length).to eq(128)
      expect(configs[0].scope).to eq(:host)
    end

    it "returns empty for down_block (no inet6)" do
      block = splitter.split(Fixtures::DOWN_BLOCK).first
      expect(described_class.parse(block)).to be_empty
    end
  end

  describe "scope extraction" do
    it "extracts link from scopeid" do
      scope = described_class.extract_scope(
        "        inet6 fe80::1  prefixlen 64  scopeid 0x20<link>",
        "fe80::1"
      )
      expect(scope).to eq(:link)
    end

    it "extracts global from scopeid" do
      scope = described_class.extract_scope(
        "        inet6 2001:db8::1  prefixlen 64  scopeid 0x0<global>",
        "2001:db8::1"
      )
      expect(scope).to eq(:global)
    end

    it "extracts host from scopeid" do
      scope = described_class.extract_scope(
        "        inet6 ::1  prefixlen 128  scopeid 0x10<host>",
        "::1"
      )
      expect(scope).to eq(:host)
    end
  end

  describe "edge cases" do
    it "raises for inet6 with no prefixlen" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        inet6 fe80::1  scopeid 0x20<link>\n        RX packets 0  bytes 0 (0.0 B)\n        RX errors 0  dropped 0  overruns 0  frame 0\n        TX packets 0  bytes 0 (0.0 B)\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      expect {
        described_class.parse(block)
      }.to raise_error(Ifconfig::MalformedBlockError) { |e|
        expect(e.message).to eq("no prefixlen found in inet6 line")
      }
    end

    it "derives :link for fe80:: with no scopeid" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        inet6 fe80::1  prefixlen 64\n        RX packets 0  bytes 0 (0.0 B)\n        RX errors 0  dropped 0  overruns 0  frame 0\n        TX packets 0  bytes 0 (0.0 B)\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      configs = described_class.parse(block)
      expect(configs[0].address).to eq(Network::IP.new("fe80::1"))
      expect(configs[0].prefix_length).to eq(64)
      expect(configs[0].scope).to eq(:link)
    end

    it "derives :global for 2001:db8:: with no scopeid" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        inet6 2001:db8::1  prefixlen 64\n        RX packets 0  bytes 0 (0.0 B)\n        RX errors 0  dropped 0  overruns 0  frame 0\n        TX packets 0  bytes 0 (0.0 B)\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      configs = described_class.parse(block)
      expect(configs[0].scope).to eq(:global)
    end

    it "strips zone ID from macOS IPv6 address" do
      raw = "lo0: flags=8049<UP,LOOPBACK,RUNNING,MULTICAST> mtu 16384\n\tinet6 fe80::1%lo0 prefixlen 64 scopeid 0x1"
      block = splitter.split(raw).first
      configs = described_class.parse(block)
      expect(configs[0].address).to eq(Network::IP.new("fe80::1"))
      expect(configs[0].prefix_length).to eq(64)
      expect(configs[0].scope).to eq(:link)
    end

    it "strips zone ID from en0-style IPv6 address" do
      raw = "en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500\n\tinet6 fe80::1c9a:5bff:fe12:3456%en0 prefixlen 64 scopeid 0x6"
      block = splitter.split(raw).first
      configs = described_class.parse(block)
      expect(configs[0].address).to eq(Network::IP.new("fe80::1c9a:5bff:fe12:3456"))
      expect(configs[0].scope).to eq(:link)
    end

    it "falls back to address derivation for unrecognized scope" do
      scope = described_class.extract_scope(
        "        inet6 fe80::1  prefixlen 64  scopeid 0x40<site>",
        "fe80::1"
      )
      expect(scope).to eq(:link)
    end
  end
end
