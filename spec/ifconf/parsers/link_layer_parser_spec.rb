RSpec.describe Ifconf::Parsers::LinkLayerParser do
  let(:splitter) { Ifconf::Parsers::RawTextSplitter }

  describe ".parse" do
    describe "eth0 block" do
      let(:ll) { described_class.parse(splitter.split(Fixtures::ETH0_BLOCK).first) }

      it "returns EthernetLinkLayer with correct attributes" do
        expect(ll).to be_a(Ifconf::EthernetLinkLayer)
        expect(ll).to have_attributes(encapsulation: :ethernet, tx_queue_len: 1000)
      end

      it "parses hardware_addr" do
        expect(ll.hardware_addr).to eq(Ifconf::MacAddress.parse("08:00:27:4e:66:a1"))
      end
    end

    it "parses lo block" do
      block = splitter.split(Fixtures::LO_BLOCK).first
      ll = described_class.parse(block)
      expect(ll).to be_a(Ifconf::LoopbackLinkLayer)
      expect(ll).to have_attributes(encapsulation: :loopback, hardware_addr: nil)
    end

    context "with ether line without txqueuelen" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  ether 08:00:27:4e:66:a1  (Ethernet)
                  RX packets 0  bytes 0 (0.0 B)
                  RX errors 0  dropped 0  overruns 0  frame 0
                  TX packets 0  bytes 0 (0.0 B)
                  TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
        RAW
      end
      let(:ll) { described_class.parse(splitter.split(raw).first) }

      it "returns EthernetLinkLayer with correct MAC" do
        expect(ll).to be_a(Ifconf::EthernetLinkLayer)
        expect(ll.hardware_addr).to eq(Ifconf::MacAddress.parse("08:00:27:4e:66:a1"))
      end

      it "has nil tx_queue_len" do
        expect(ll).to have_attributes(tx_queue_len: nil)
      end
    end

    context "with no link/ether/loop line" do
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

      it "returns UnknownLinkLayer" do
        ll = described_class.parse(splitter.split(raw).first)
        expect(ll).to be_a(Ifconf::UnknownLinkLayer)
        expect(ll).to have_attributes(encapsulation: :unknown, hardware_addr: nil)
      end
    end

    context "with corrupted MAC on ether line" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  ether ZZ:ZZ:ZZ:ZZ:ZZ:ZZ  txqueuelen 1000  (Ethernet)
                  RX packets 0  bytes 0 (0.0 B)
                  RX errors 0  dropped 0  overruns 0  frame 0
                  TX packets 0  bytes 0 (0.0 B)
                  TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
        RAW
      end

      it "raises MalformedBlockError" do
        block = splitter.split(raw).first
        expect { described_class.parse(block) }
          .to raise_error(Ifconf::MalformedBlockError, "invalid MAC address on ether line")
      end
    end
  end
end
