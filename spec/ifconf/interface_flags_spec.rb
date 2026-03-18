RSpec.describe Ifconf::InterfaceFlags do
  describe ".parse" do
    context "with eth0 flags" do
      let(:flags) { described_class.parse(4163, %w[UP BROADCAST RUNNING MULTICAST], 1500) }

      it "parses flag set and raw_value" do
        expect(flags.flags).to eq(Set[:up, :broadcast, :running, :multicast])
        expect(flags.raw_value).to eq(4163)
      end

      it "parses mtu" do
        expect(flags.mtu).to eq(1500)
      end
    end

    it "parses lo flags" do
      flags = described_class.parse(73, %w[UP LOOPBACK RUNNING], 65_536)
      expect(flags.flags).to eq(Set[:up, :loopback, :running])
      expect(flags.mtu).to eq(65_536)
    end

    it "parses down interface flags" do
      flags = described_class.parse(4098, %w[BROADCAST MULTICAST], 1500)
      expect(flags.flags).to eq(Set[:broadcast, :multicast])
    end

    it "warns but succeeds on unknown flags" do
      expect {
        described_class.parse(1, %w[XYZZY], 1500)
      }.to output(/unknown flag: XYZZY/).to_stderr
    end
  end

  describe "predicates on eth0 flags" do
    let(:flags) { described_class.parse(4163, %w[UP BROADCAST RUNNING MULTICAST], 1500) }

    it { expect(flags).to be_up }
    it { expect(flags).to be_broadcast }
    it { expect(flags).to be_running }
    it { expect(flags).to be_multicast }
    it { expect(flags).not_to be_loopback }
    it { expect(flags).not_to be_promisc }
    it { expect(flags).to be_operational }
  end

  describe "predicates on lo flags" do
    let(:flags) { described_class.parse(73, %w[UP LOOPBACK RUNNING], 65_536) }

    it { expect(flags).to be_loopback }
    it { expect(flags).not_to be_broadcast }
    it { expect(flags).to be_operational }
  end

  describe "predicates on down interface" do
    let(:flags) { described_class.parse(4098, %w[BROADCAST MULTICAST], 1500) }

    it { expect(flags).not_to be_up }
    it { expect(flags).not_to be_operational }
  end

  describe "#flag?" do
    let(:flags) { described_class.parse(4163, %w[UP BROADCAST RUNNING MULTICAST], 1500) }

    it "returns true for present flag" do
      expect(flags.flag?(:up)).to be true
    end

    it "returns false for absent flag" do
      expect(flags.flag?(:promisc)).to be false
    end
  end

  describe "macOS flags" do
    it "accepts mtu 0" do
      flags = described_class.parse(8802, %w[BROADCAST SIMPLEX MULTICAST], 0)
      expect(flags.mtu).to eq(0)
    end

    it "recognizes SMART and SIMPLEX as known flags" do
      expect {
        described_class.parse(8863, %w[UP BROADCAST SMART RUNNING SIMPLEX MULTICAST], 1500)
      }.not_to output.to_stderr
    end
  end

  describe "invariants" do
    it "raises for negative mtu" do
      expect { described_class.parse(1, %w[UP], -1) }.to raise_error(Ifconf::Error)
    end
  end

  it "is frozen after construction" do
    flags = described_class.parse(4163, %w[UP BROADCAST RUNNING MULTICAST], 1500)
    expect(flags).to be_frozen
  end
end
