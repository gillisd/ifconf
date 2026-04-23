RSpec.describe Ifconf::InterfaceStatistics do
  let(:eth0_stats) do
    described_class.build(
      rx: { packets: 154_823, bytes: 114_523_789, errors: 3, dropped: 1, overruns: 0, frame: 0 },
      tx: { packets: 98_234, bytes: 8_765_432, errors: 0, dropped: 0, overruns: 0, carrier: 0 },
      collisions: 0,
    )
  end

  let(:zero_stats) { described_class.zero }

  describe ".build" do
    it "stores rx counters" do
      expect(eth0_stats.rx_packets).to eq(154_823)
      expect(eth0_stats.rx_bytes).to eq(114_523_789)
    end

    it "stores tx counters" do
      expect(eth0_stats.tx_packets).to eq(98_234)
      expect(eth0_stats.tx_bytes).to eq(8_765_432)
    end

    it "stores error counters" do
      expect(eth0_stats.rx_errors).to eq(3)
      expect(eth0_stats.tx_errors).to eq(0)
    end

    it "stores dropped and collision counters" do
      expect(eth0_stats.rx_dropped).to eq(1)
      expect(eth0_stats.tx_dropped).to eq(0)
    end

    it "stores collisions" do
      expect(eth0_stats.collisions).to eq(0)
    end
  end

  describe ".zero" do
    it "has zero packet counters" do
      expect(zero_stats.rx_packets).to eq(0)
      expect(zero_stats.tx_packets).to eq(0)
    end

    it "has zero byte counters" do
      expect(zero_stats.rx_bytes).to eq(0)
      expect(zero_stats.tx_bytes).to eq(0)
    end
  end

  describe "aggregates" do
    it "computes total_packets" do
      expect(eth0_stats.total_packets).to eq(253_057)
    end

    it "computes total_bytes" do
      expect(eth0_stats.total_bytes).to eq(123_289_221)
    end

    it "computes total_errors" do
      expect(eth0_stats.total_errors).to eq(3)
    end

    it "computes total_dropped" do
      expect(eth0_stats.total_dropped).to eq(1)
    end
  end

  describe "#error_rate" do
    it "computes for eth0" do
      expect(eth0_stats.error_rate).to be_within(0.00000001).of(0.00001185)
    end

    it "returns 0.0 for zero stats" do
      expect(zero_stats.error_rate).to eq(0.0)
    end
  end

  describe "#healthy?" do
    it "returns false for eth0 (has rx_errors)" do
      expect(eth0_stats).not_to be_healthy
    end

    it "returns true for zero stats" do
      expect(zero_stats).to be_healthy
    end
  end

  describe "human-readable bytes" do
    it "formats rx_bytes for eth0" do
      expect(eth0_stats.rx_bytes_human).to eq("109.2 MiB")
    end

    it "formats tx_bytes for eth0" do
      expect(eth0_stats.tx_bytes_human).to eq("8.3 MiB")
    end
  end

  describe "#to_h" do
    it "returns a hash whose keys match COUNTER_KEYS" do
      expect(eth0_stats.to_h.keys).to eq(described_class::COUNTER_KEYS)
    end

    it "reflects the stored counter values" do
      expect(eth0_stats.to_h)
        .to include(rx_packets: 154_823, rx_bytes: 114_523_789, tx_packets: 98_234, collisions: 0)
    end

    it "dispatches each value through the public reader rather than the ivar (issue ebd12240)" do
      subclass = Class.new(described_class) do
        define_method(:rx_packets) { :from_reader }
      end
      stats = subclass.build(rx: { packets: 0 })
      expect(stats.to_h[:rx_packets]).to eq(:from_reader)
    end
  end

  describe "invariants" do
    it "raises for negative counter" do
      expect {
        described_class.build(rx: { packets: -1 })
      }.to raise_error(Ifconf::Error)
    end
  end

  it "is frozen after construction" do
    expect(eth0_stats).to be_frozen
  end
end
