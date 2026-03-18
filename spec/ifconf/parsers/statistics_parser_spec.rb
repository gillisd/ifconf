RSpec.describe Ifconf::Parsers::StatisticsParser do
  let(:splitter) { Ifconf::Parsers::RawTextSplitter }

  describe ".parse" do
    describe "eth0 block" do
      let(:stats) { described_class.parse(splitter.split(Fixtures::ETH0_BLOCK).first) }

      it "parses rx_packets and tx_packets" do
        expect(stats.rx_packets).to eq(154_823)
        expect(stats.tx_packets).to eq(98_234)
      end

      it "parses rx_bytes and tx_bytes" do
        expect(stats.rx_bytes).to eq(114_523_789)
        expect(stats.tx_bytes).to eq(8_765_432)
      end

      it "parses rx_errors and tx_errors" do
        expect(stats.rx_errors).to eq(3)
        expect(stats.tx_errors).to eq(0)
      end

      it "parses rx_dropped and tx_dropped" do
        expect(stats.rx_dropped).to eq(1)
        expect(stats.tx_dropped).to eq(0)
      end

      it "parses rx_overruns and tx_overruns" do
        expect(stats.rx_overruns).to eq(0)
        expect(stats.tx_overruns).to eq(0)
      end

      it "parses rx_frame, tx_carrier, and collisions" do
        expect(stats).to have_attributes(rx_frame: 0, tx_carrier: 0, collisions: 0)
      end
    end

    describe "lo block" do
      let(:stats) { described_class.parse(splitter.split(Fixtures::LO_BLOCK).first) }

      it "parses rx_packets and tx_packets" do
        expect(stats.rx_packets).to eq(1024)
        expect(stats.tx_packets).to eq(1024)
      end

      it "parses rx_bytes and tx_bytes" do
        expect(stats.rx_bytes).to eq(82_432)
        expect(stats.tx_bytes).to eq(82_432)
      end

      it "parses errors as zero" do
        expect(stats.rx_errors).to eq(0)
        expect(stats.tx_errors).to eq(0)
      end
    end

    describe "down_block (all zeros)" do
      let(:stats) { described_class.parse(splitter.split(Fixtures::DOWN_BLOCK).first) }

      it "parses rx_packets and tx_packets as zero" do
        expect(stats.rx_packets).to eq(0)
        expect(stats.tx_packets).to eq(0)
      end

      it "parses rx_bytes and tx_bytes as zero" do
        expect(stats.rx_bytes).to eq(0)
        expect(stats.tx_bytes).to eq(0)
      end
    end

    context "when RX packets line missing" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  TX packets 0  bytes 0 (0.0 B)
                  TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
        RAW
      end

      it "returns zero stats" do
        stats = described_class.parse(splitter.split(raw).first)
        expect(stats).to eq(Ifconf::InterfaceStatistics.zero)
      end
    end

    context "when TX packets line missing" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  RX packets 0  bytes 0 (0.0 B)
                  RX errors 0  dropped 0  overruns 0  frame 0
        RAW
      end

      it "returns zero stats" do
        stats = described_class.parse(splitter.split(raw).first)
        expect(stats).to eq(Ifconf::InterfaceStatistics.zero)
      end
    end

    context "when no statistics lines present" do
      let(:raw) do
        <<~RAW
          en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500
          \tether 88:66:5a:12:34:56
          \tinet 192.168.1.5 netmask 0xffffff00 broadcast 192.168.1.255
        RAW
      end

      it "returns zero stats" do
        stats = described_class.parse(splitter.split(raw).first)
        expect(stats).to eq(Ifconf::InterfaceStatistics.zero)
      end
    end

    context "when error lines missing" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  RX packets 1024  bytes 82432 (80.5 KiB)
                  TX packets 1024  bytes 82432 (80.5 KiB)
        RAW
      end
      let(:stats) { described_class.parse(splitter.split(raw).first) }

      it "defaults rx error counters to 0" do
        expect(stats.rx_errors).to eq(0)
        expect(stats.rx_dropped).to eq(0)
      end

      it "defaults rx overruns and frame to 0" do
        expect(stats.rx_overruns).to eq(0)
        expect(stats.rx_frame).to eq(0)
      end
    end

    context "with missing human-readable suffix" do
      let(:raw) do
        <<~RAW
          test0: flags=4163<UP>  mtu 1500
                  RX packets 1024  bytes 82432
                  RX errors 0  dropped 0  overruns 0  frame 0
                  TX packets 1024  bytes 82432
                  TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
        RAW
      end

      it "parses rx_packets and rx_bytes correctly" do
        stats = described_class.parse(splitter.split(raw).first)
        expect(stats.rx_packets).to eq(1024)
        expect(stats.rx_bytes).to eq(82_432)
      end
    end
  end
end
