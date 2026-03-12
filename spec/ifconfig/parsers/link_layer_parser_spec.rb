# frozen_string_literal: true

RSpec.describe Ifconfig::Parsers::LinkLayerParser do
  let(:splitter) { Ifconfig::Parsers::RawTextSplitter }

  describe ".parse" do
    it "parses eth0 block" do
      block = splitter.split(Fixtures::ETH0_BLOCK).first
      ll = described_class.parse(block)
      expect(ll).to be_a(Ifconfig::EthernetLinkLayer)
      expect(ll).to have_attributes(encapsulation: :ethernet, tx_queue_len: 1000)
      expect(ll.hardware_addr).to eq(Ifconfig::MacAddress.parse("08:00:27:4e:66:a1"))
    end

    it "parses lo block" do
      block = splitter.split(Fixtures::LO_BLOCK).first
      ll = described_class.parse(block)
      expect(ll).to be_a(Ifconfig::LoopbackLinkLayer)
      expect(ll).to have_attributes(encapsulation: :loopback, hardware_addr: nil, tx_queue_len: 1000)
    end

    it "handles ether line without txqueuelen" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        ether 08:00:27:4e:66:a1  (Ethernet)\n        RX packets 0  bytes 0 (0.0 B)\n        RX errors 0  dropped 0  overruns 0  frame 0\n        TX packets 0  bytes 0 (0.0 B)\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      ll = described_class.parse(block)
      expect(ll).to be_a(Ifconfig::EthernetLinkLayer)
      expect(ll.hardware_addr).to eq(Ifconfig::MacAddress.parse("08:00:27:4e:66:a1"))
      expect(ll).to have_attributes(tx_queue_len: nil)
    end

    it "handles block with no link/ether/loop line" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        inet 10.0.0.1  netmask 255.255.255.0\n        RX packets 0  bytes 0 (0.0 B)\n        RX errors 0  dropped 0  overruns 0  frame 0\n        TX packets 0  bytes 0 (0.0 B)\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      ll = described_class.parse(block)
      expect(ll).to be_a(Ifconfig::UnknownLinkLayer)
      expect(ll).to have_attributes(encapsulation: :unknown, hardware_addr: nil)
    end

    it "raises for corrupted MAC on ether line" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        ether ZZ:ZZ:ZZ:ZZ:ZZ:ZZ  txqueuelen 1000  (Ethernet)\n        RX packets 0  bytes 0 (0.0 B)\n        RX errors 0  dropped 0  overruns 0  frame 0\n        TX packets 0  bytes 0 (0.0 B)\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      expect {
        described_class.parse(block)
      }.to raise_error(Ifconfig::MalformedBlockError) { |e|
        expect(e.message).to eq("invalid MAC address on ether line")
      }
    end
  end
end
