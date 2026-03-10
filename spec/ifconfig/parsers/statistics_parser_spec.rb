# frozen_string_literal: true

RSpec.describe Ifconfig::Parsers::StatisticsParser do
  let(:splitter) { Ifconfig::Parsers::RawTextSplitter }

  describe ".parse" do
    it "parses eth0 block" do
      block = splitter.split(Fixtures::ETH0_BLOCK).first
      stats = described_class.parse(block)
      expect(stats.rx_packets).to eq(154_823)
      expect(stats.tx_packets).to eq(98_234)
      expect(stats.rx_bytes).to eq(114_523_789)
      expect(stats.tx_bytes).to eq(8_765_432)
      expect(stats.rx_errors).to eq(3)
      expect(stats.tx_errors).to eq(0)
      expect(stats.rx_dropped).to eq(1)
      expect(stats.tx_dropped).to eq(0)
      expect(stats.rx_overruns).to eq(0)
      expect(stats.tx_overruns).to eq(0)
      expect(stats.rx_frame).to eq(0)
      expect(stats.tx_carrier).to eq(0)
      expect(stats.collisions).to eq(0)
    end

    it "parses lo block" do
      block = splitter.split(Fixtures::LO_BLOCK).first
      stats = described_class.parse(block)
      expect(stats.rx_packets).to eq(1024)
      expect(stats.tx_packets).to eq(1024)
      expect(stats.rx_bytes).to eq(82_432)
      expect(stats.tx_bytes).to eq(82_432)
      expect(stats.rx_errors).to eq(0)
      expect(stats.tx_errors).to eq(0)
    end

    it "parses down_block (all zeros)" do
      block = splitter.split(Fixtures::DOWN_BLOCK).first
      stats = described_class.parse(block)
      expect(stats.rx_packets).to eq(0)
      expect(stats.tx_packets).to eq(0)
      expect(stats.rx_bytes).to eq(0)
      expect(stats.tx_bytes).to eq(0)
    end

    it "raises when RX packets line missing" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        TX packets 0  bytes 0 (0.0 B)\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      expect {
        described_class.parse(block)
      }.to raise_error(Ifconfig::MalformedBlockError) { |e|
        expect(e.message).to eq("no RX packets line found in block")
      }
    end

    it "raises when TX packets line missing" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        RX packets 0  bytes 0 (0.0 B)\n        RX errors 0  dropped 0  overruns 0  frame 0"
      block = splitter.split(raw).first
      expect {
        described_class.parse(block)
      }.to raise_error(Ifconfig::MalformedBlockError) { |e|
        expect(e.message).to eq("no TX packets line found in block")
      }
    end

    it "defaults error counters to 0 when error lines missing" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        RX packets 1024  bytes 82432 (80.5 KiB)\n        TX packets 1024  bytes 82432 (80.5 KiB)"
      block = splitter.split(raw).first
      stats = described_class.parse(block)
      expect(stats.rx_errors).to eq(0)
      expect(stats.rx_dropped).to eq(0)
      expect(stats.rx_overruns).to eq(0)
      expect(stats.rx_frame).to eq(0)
    end

    it "handles missing human-readable suffix" do
      raw = "test0: flags=4163<UP>  mtu 1500\n        RX packets 1024  bytes 82432\n        RX errors 0  dropped 0  overruns 0  frame 0\n        TX packets 1024  bytes 82432\n        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0"
      block = splitter.split(raw).first
      stats = described_class.parse(block)
      expect(stats.rx_packets).to eq(1024)
      expect(stats.rx_bytes).to eq(82_432)
    end
  end
end
