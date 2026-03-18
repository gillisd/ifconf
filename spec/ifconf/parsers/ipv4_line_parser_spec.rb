RSpec.describe Ifconf::Parsers::Ipv4LineParser do
  let(:splitter) { Ifconf::Parsers::RawTextSplitter }

  describe ".parse" do
    describe "eth0 block" do
      let(:config) { described_class.parse(splitter.split(Fixtures::ETH0_BLOCK).first) }

      it "parses address and prefix_length" do
        expect(config.address).to eq(Network::IP.new("192.168.1.42"))
        expect(config).to have_attributes(prefix_length: 24)
      end

      it "parses broadcast" do
        expect(config.broadcast).to eq(Network::IP.new("192.168.1.255"))
      end
    end

    describe "lo block" do
      let(:config) { described_class.parse(splitter.split(Fixtures::LO_BLOCK).first) }

      it "parses address and prefix_length" do
        expect(config.address).to eq(Network::IP.new("127.0.0.1"))
        expect(config).to have_attributes(prefix_length: 8)
      end

      it "has nil broadcast" do
        expect(config.broadcast).to be_nil
      end
    end

    it "returns nil for down_block (no inet line)" do
      block = splitter.split(Fixtures::DOWN_BLOCK).first
      expect(described_class.parse(block)).to be_nil
    end

    context "when inet has no netmask" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  inet 192.168.1.42  broadcast 192.168.1.255
                  RX packets 0  bytes 0 (0.0 B)
                  RX errors 0  dropped 0  overruns 0  frame 0
                  TX packets 0  bytes 0 (0.0 B)
                  TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
        RAW
      end

      it "raises MalformedBlockError" do
        block = splitter.split(raw).first
        expect { described_class.parse(block) }
          .to raise_error(Ifconf::MalformedBlockError, "no netmask found in inet line")
      end
    end

    context "when address is invalid IP" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  inet not-an-ip  netmask 255.255.255.0
                  RX packets 0  bytes 0 (0.0 B)
                  RX errors 0  dropped 0  overruns 0  frame 0
                  TX packets 0  bytes 0 (0.0 B)
                  TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
        RAW
      end

      it "raises MalformedBlockError" do
        block = splitter.split(raw).first
        expect { described_class.parse(block) }
          .to raise_error(Ifconf::MalformedBlockError)
      end
    end

    context "with inet, netmask, but no broadcast" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  inet 10.0.0.1  netmask 255.255.255.0
                  RX packets 0  bytes 0 (0.0 B)
                  RX errors 0  dropped 0  overruns 0  frame 0
                  TX packets 0  bytes 0 (0.0 B)
                  TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
        RAW
      end
      let(:config) { described_class.parse(splitter.split(raw).first) }

      it "parses address and prefix_length" do
        expect(config.address).to eq(Network::IP.new("10.0.0.1"))
        expect(config).to have_attributes(prefix_length: 24)
      end

      it "has nil broadcast" do
        expect(config.broadcast).to be_nil
      end
    end

    context "with macOS hex netmask" do
      let(:raw) do
        <<~RAW
          en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500
          \tether 88:66:5a:12:34:56
          \tinet 192.168.1.5 netmask 0xffffff00 broadcast 192.168.1.255
        RAW
      end
      let(:config) { described_class.parse(splitter.split(raw).first) }

      it "parses address and prefix_length" do
        expect(config.address).to eq(Network::IP.new("192.168.1.5"))
        expect(config).to have_attributes(prefix_length: 24)
      end

      it "parses broadcast" do
        expect(config.broadcast).to eq(Network::IP.new("192.168.1.255"))
      end
    end

    context "with macOS loopback hex netmask" do
      let(:raw) do
        <<~RAW
          lo0: flags=8049<UP,LOOPBACK,RUNNING,MULTICAST> mtu 16384
          \tinet 127.0.0.1 netmask 0xff000000
        RAW
      end

      it "parses address and prefix_length" do
        config = described_class.parse(splitter.split(raw).first)
        expect(config.address).to eq(Network::IP.new("127.0.0.1"))
        expect(config).to have_attributes(prefix_length: 8)
      end
    end

    context "with two inet lines" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  inet 192.168.1.42  netmask 255.255.255.0  broadcast 192.168.1.255
                  inet 10.0.0.1  netmask 255.0.0.0
                  RX packets 0  bytes 0 (0.0 B)
                  RX errors 0  dropped 0  overruns 0  frame 0
                  TX packets 0  bytes 0 (0.0 B)
                  TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
        RAW
      end

      it "uses only the first inet line" do
        config = described_class.parse(splitter.split(raw).first)
        expect(config.address).to eq(Network::IP.new("192.168.1.42"))
      end
    end
  end
end
