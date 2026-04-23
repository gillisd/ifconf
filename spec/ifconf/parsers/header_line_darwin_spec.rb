RSpec.describe Ifconf::Parsers::HeaderLine do
  describe "macOS header" do
    subject { described_class.new("en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500") }

    it "parses the interface name" do
      expect(subject.name).to eq("en0")
    end

    it "parses the flags integer" do
      expect(subject.flags_int).to eq(8863)
    end

    it "parses the SMART and SIMPLEX flag names" do
      expect(subject.flag_names).to eq(%w[UP BROADCAST SMART RUNNING SIMPLEX MULTICAST])
    end

    it "parses the mtu" do
      expect(subject.mtu).to eq(1500)
    end
  end

  describe "macOS with mtu 0" do
    subject { described_class.new("ap1: flags=8802<BROADCAST,SIMPLEX,MULTICAST> mtu 0") }

    it "parses the interface name" do
      expect(subject.name).to eq("ap1")
    end

    it "accepts mtu 0" do
      expect(subject.mtu).to eq(0)
    end
  end

  describe "macOS bridge100 with hex-letter flag value (issue E03CE320)" do
    subject do
      described_class.new(
        "bridge100: flags=8a63<UP,BROADCAST,SMART,RUNNING,ALLMULTI,SIMPLEX,MULTICAST> mtu 1500",
      )
    end

    it "parses the interface name" do
      expect(subject.name).to eq("bridge100")
    end

    it "parses flags_int as hexadecimal when letters are present" do
      expect(subject.flags_int).to eq(0x8a63)
    end

    it "parses all flag names" do
      expect(subject.flag_names).to eq(%w[UP BROADCAST SMART RUNNING ALLMULTI SIMPLEX MULTICAST])
    end

    it "parses the mtu" do
      expect(subject.mtu).to eq(1500)
    end
  end
end
