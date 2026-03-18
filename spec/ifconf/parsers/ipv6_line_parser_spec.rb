RSpec.describe Ifconf::Parsers::Ipv6LineParser do
  let(:splitter) { Ifconf::Parsers::RawTextSplitter }

  describe ".parse" do
    describe "eth0 block (2 inet6 lines)" do
      let(:configs) { described_class.parse(splitter.split(Fixtures::ETH0_BLOCK).first) }

      it "returns 2 configs" do
        expect(configs.length).to eq(2)
      end

      it "parses first config as link-local" do
        expect(configs[0].address).to eq(Network::IP.new("fe80::a00:27ff:fe4e:66a1"))
        expect(configs[0]).to have_attributes(prefix_length: 64, scope: :link)
      end

      it "parses second config as global" do
        expect(configs[1].address).to eq(Network::IP.new("2001:db8::1"))
        expect(configs[1]).to have_attributes(prefix_length: 64, scope: :global)
      end
    end

    describe "lo block (1 inet6 line)" do
      let(:configs) { described_class.parse(splitter.split(Fixtures::LO_BLOCK).first) }

      it "returns 1 config with host scope" do
        expect(configs.length).to eq(1)
        expect(configs[0].address).to eq(Network::IP.new("::1"))
      end

      it "has correct prefix_length and scope" do
        expect(configs[0]).to have_attributes(prefix_length: 128, scope: :host)
      end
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
        "fe80::1",
      )
      expect(scope).to eq(:link)
    end

    it "extracts global from scopeid" do
      scope = described_class.extract_scope(
        "        inet6 2001:db8::1  prefixlen 64  scopeid 0x0<global>",
        "2001:db8::1",
      )
      expect(scope).to eq(:global)
    end

    it "extracts host from scopeid" do
      scope = described_class.extract_scope(
        "        inet6 ::1  prefixlen 128  scopeid 0x10<host>",
        "::1",
      )
      expect(scope).to eq(:host)
    end
  end

  describe "edge cases" do
    context "when inet6 has no prefixlen" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  inet6 fe80::1  scopeid 0x20<link>
                  RX packets 0  bytes 0 (0.0 B)
                  RX errors 0  dropped 0  overruns 0  frame 0
                  TX packets 0  bytes 0 (0.0 B)
                  TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
        RAW
      end

      it "raises MalformedBlockError" do
        block = splitter.split(raw).first
        expect { described_class.parse(block) }
          .to raise_error(Ifconf::MalformedBlockError, "no prefixlen found in inet6 line")
      end
    end

    context "with fe80:: and no scopeid" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  inet6 fe80::1  prefixlen 64
                  RX packets 0  bytes 0 (0.0 B)
                  RX errors 0  dropped 0  overruns 0  frame 0
                  TX packets 0  bytes 0 (0.0 B)
                  TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
        RAW
      end
      let(:configs) { described_class.parse(splitter.split(raw).first) }

      it "derives :link scope" do
        expect(configs[0].address).to eq(Network::IP.new("fe80::1"))
        expect(configs[0]).to have_attributes(prefix_length: 64, scope: :link)
      end
    end

    context "with 2001:db8:: and no scopeid" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  inet6 2001:db8::1  prefixlen 64
                  RX packets 0  bytes 0 (0.0 B)
                  RX errors 0  dropped 0  overruns 0  frame 0
                  TX packets 0  bytes 0 (0.0 B)
                  TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
        RAW
      end

      it "derives :global scope" do
        configs = described_class.parse(splitter.split(raw).first)
        expect(configs[0].scope).to eq(:global)
      end
    end

    context "with macOS zone ID on lo0" do
      let(:raw) do
        <<~RAW
          lo0: flags=8049<UP,LOOPBACK,RUNNING,MULTICAST> mtu 16384
          \tinet6 fe80::1%lo0 prefixlen 64 scopeid 0x1
        RAW
      end
      let(:configs) { described_class.parse(splitter.split(raw).first) }

      it "strips zone ID from address" do
        expect(configs[0].address).to eq(Network::IP.new("fe80::1"))
        expect(configs[0]).to have_attributes(prefix_length: 64, scope: :link)
      end
    end

    context "with macOS zone ID on en0" do
      let(:raw) do
        <<~RAW
          en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500
          \tinet6 fe80::1c9a:5bff:fe12:3456%en0 prefixlen 64 scopeid 0x6
        RAW
      end
      let(:configs) { described_class.parse(splitter.split(raw).first) }

      it "strips zone ID and derives link scope" do
        expect(configs[0].address).to eq(Network::IP.new("fe80::1c9a:5bff:fe12:3456"))
        expect(configs[0].scope).to eq(:link)
      end
    end

    it "falls back to address derivation for unrecognized scope" do
      scope = described_class.extract_scope(
        "        inet6 fe80::1  prefixlen 64  scopeid 0x40<site>",
        "fe80::1",
      )
      expect(scope).to eq(:link)
    end
  end
end
