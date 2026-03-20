RSpec.describe Ifconf::Parsers::StatisticsGroup do
  let(:splitter) { Ifconf::Parsers::RawTextSplitter }

  describe "eth0 block" do
    subject { described_class.new(splitter.split(Fixtures::ETH0_BLOCK).first) }

    it { expect(subject.receive).to include(packets: 154_823, bytes: 114_523_789) }
    it { expect(subject.receive).to include(errors: 3, dropped: 1, overruns: 0, frame: 0) }
    it { expect(subject.receive.keys).to contain_exactly(:packets, :bytes, :errors, :dropped, :overruns, :frame) }
    it { expect(subject.transmit).to include(packets: 98_234, bytes: 8_765_432) }
    it { expect(subject.transmit).to include(errors: 0, dropped: 0, overruns: 0, carrier: 0) }
    it { expect(subject.transmit.keys).to contain_exactly(:packets, :bytes, :errors, :dropped, :overruns, :carrier) }
    it { expect(subject.collisions).to eq(0) }
    it { expect(subject).to be_present }
    it { expect(subject).to be_frozen }
  end

  describe "lo block" do
    subject { described_class.new(splitter.split(Fixtures::LO_BLOCK).first) }

    it { expect(subject.receive).to include(packets: 1024, bytes: 82_432) }
    it { expect(subject.transmit).to include(packets: 1024, bytes: 82_432) }
    it { expect(subject).to be_present }
  end

  describe "down block (all zeros)" do
    subject { described_class.new(splitter.split(Fixtures::DOWN_BLOCK).first) }

    it { expect(subject.receive[:packets]).to eq(0) }
    it { expect(subject.transmit[:packets]).to eq(0) }
    it { expect(subject).to be_present }
  end

  describe "block with no statistics lines" do
    let(:raw) do
      <<~RAW
        en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500
        \tether 88:66:5a:12:34:56
        \tinet 192.168.1.5 netmask 0xffffff00 broadcast 192.168.1.255
      RAW
    end

    subject { described_class.new(splitter.split(raw).first) }

    it { expect(subject).not_to be_present }
    it { expect(subject.receive[:packets]).to eq(0) }
    it { expect(subject.transmit[:packets]).to eq(0) }
    it { expect(subject.collisions).to eq(0) }
  end

  describe "block missing RX packets line" do
    let(:raw) do
      <<~RAW
        test0: flags=4163<UP>  mtu 1500
                TX packets 0  bytes 0 (0.0 B)
                TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
      RAW
    end

    subject { described_class.new(splitter.split(raw).first) }

    it { expect(subject).not_to be_present }
    it { expect(subject.receive[:packets]).to eq(0) }
  end

  describe "block missing TX packets line" do
    let(:raw) do
      <<~RAW
        test0: flags=4163<UP>  mtu 1500
                RX packets 0  bytes 0 (0.0 B)
                RX errors 0  dropped 0  overruns 0  frame 0
      RAW
    end

    subject { described_class.new(splitter.split(raw).first) }

    it { expect(subject).not_to be_present }
    it { expect(subject.transmit[:packets]).to eq(0) }
  end

  describe "block with packets but missing error lines" do
    let(:raw) do
      <<~RAW
        test0: flags=4163<UP>  mtu 1500
                RX packets 1024  bytes 82432 (80.5 KiB)
                TX packets 1024  bytes 82432 (80.5 KiB)
      RAW
    end

    subject { described_class.new(splitter.split(raw).first) }

    it { expect(subject).to be_present }
    it { expect(subject.receive[:errors]).to eq(0) }
    it { expect(subject.receive[:dropped]).to eq(0) }
    it { expect(subject.receive[:overruns]).to eq(0) }
    it { expect(subject.receive[:frame]).to eq(0) }
  end

  describe "missing human-readable suffix" do
    let(:raw) do
      <<~RAW
        test0: flags=4163<UP>  mtu 1500
                RX packets 1024  bytes 82432
                RX errors 0  dropped 0  overruns 0  frame 0
                TX packets 1024  bytes 82432
                TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
      RAW
    end

    subject { described_class.new(splitter.split(raw).first) }

    it { expect(subject.receive[:packets]).to eq(1024) }
    it { expect(subject.receive[:bytes]).to eq(82_432) }
  end
end
