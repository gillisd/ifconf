RSpec.describe Ifconf::Parsers::LinkLayerLine do
  let(:splitter) { Ifconf::Parsers::RawTextSplitter }

  describe "eth0 block" do
    subject { described_class.new(splitter.split(Fixtures::ETH0_BLOCK).first) }

    it { expect(subject.encapsulation).to eq("Ethernet") }
    it { expect(subject.mac).to eq("08:00:27:4e:66:a1") }
    it { expect(subject.tx_queue_len).to eq(1000) }
    it { expect(subject).to be_frozen }
  end

  describe "lo block" do
    subject { described_class.new(splitter.split(Fixtures::LO_BLOCK).first) }

    it { expect(subject.encapsulation).to eq("Local Loopback") }
    it { expect(subject.mac).to be_nil }
    it { expect(subject.tx_queue_len).to eq(1000) }
  end

  describe "block with ether but no txqueuelen" do
    let(:raw) do
      <<~RAW
        test0: flags=4163<UP>  mtu 1500
                ether 08:00:27:4e:66:a1  (Ethernet)
      RAW
    end

    subject { described_class.new(splitter.split(raw).first) }

    it { expect(subject.encapsulation).to eq("Ethernet") }
    it { expect(subject.mac).to eq("08:00:27:4e:66:a1") }
    it { expect(subject.tx_queue_len).to be_nil }
  end

  describe "block with no ether/loop line" do
    let(:raw) do
      <<~RAW
        test0: flags=4163<UP>  mtu 1500
                inet 10.0.0.1  netmask 255.255.255.0
      RAW
    end

    subject { described_class.new(splitter.split(raw).first) }

    it { expect(subject.encapsulation).to eq("Unknown") }
    it { expect(subject.mac).to be_nil }
  end

  describe "corrupted MAC on ether line" do
    let(:raw) do
      <<~RAW
        test0: flags=4163<UP>  mtu 1500
                ether ZZ:ZZ:ZZ:ZZ:ZZ:ZZ  txqueuelen 1000  (Ethernet)
      RAW
    end

    it "raises MalformedBlockError" do
      block = splitter.split(raw).first
      expect { described_class.new(block) }
        .to raise_error(Ifconf::MalformedBlockError, "invalid MAC address on ether line")
    end
  end
end
