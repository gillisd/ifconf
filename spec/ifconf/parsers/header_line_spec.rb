RSpec.describe Ifconf::Parsers::HeaderLine do
  describe "eth0 header" do
    subject { described_class.new("eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500") }

    it { expect(subject.name).to eq("eth0") }
    it { expect(subject.flags_int).to eq(4163) }
    it { expect(subject.flag_names).to eq(%w[UP BROADCAST RUNNING MULTICAST]) }
    it { expect(subject.mtu).to eq(1500) }
    it { expect(subject).to be_frozen }
  end

  describe "lo header" do
    subject { described_class.new("lo: flags=73<UP,LOOPBACK,RUNNING>  mtu 65536") }

    it { expect(subject.name).to eq("lo") }
    it { expect(subject.flags_int).to eq(73) }
    it { expect(subject.flag_names).to eq(%w[UP LOOPBACK RUNNING]) }
    it { expect(subject.mtu).to eq(65_536) }
  end

  describe "enp0s8 header" do
    subject { described_class.new("enp0s8: flags=4098<BROADCAST,MULTICAST>  mtu 1500") }

    it { expect(subject.name).to eq("enp0s8") }
    it { expect(subject.flags_int).to eq(4098) }
    it { expect(subject.flag_names).to eq(%w[BROADCAST MULTICAST]) }
  end

  describe "sub-interface name with colon" do
    subject { described_class.new("br0:1: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500") }

    it { expect(subject.name).to eq("br0:1") }
  end

  describe "trailing newline" do
    subject { described_class.new("eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500\n") }

    it { expect(subject.name).to eq("eth0") }
    it { expect(subject.mtu).to eq(1500) }
  end

  describe "empty angle brackets" do
    subject { described_class.new("eth0: flags=4163<>  mtu 1500") }

    it { expect(subject.name).to eq("eth0") }
    it { expect(subject.flag_names).to eq([]) }
    it { expect(subject.mtu).to eq(1500) }
  end

  describe "macOS header" do
    subject { described_class.new("en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500") }

    it { expect(subject.name).to eq("en0") }
    it { expect(subject.flags_int).to eq(8863) }
    it { expect(subject.flag_names).to eq(%w[UP BROADCAST SMART RUNNING SIMPLEX MULTICAST]) }
    it { expect(subject.mtu).to eq(1500) }
  end

  describe "macOS with mtu 0" do
    subject { described_class.new("ap1: flags=8802<BROADCAST,SIMPLEX,MULTICAST> mtu 0") }

    it { expect(subject.name).to eq("ap1") }
    it { expect(subject.mtu).to eq(0) }
  end

  describe "error cases" do
    it "raises MalformedBlockError for garbage line" do
      expect { described_class.new("garbage line with no structure") }
        .to raise_error(Ifconf::MalformedBlockError, "no flags= pattern found in header line")
    end

    it "raises MalformedBlockError when mtu is missing" do
      expect { described_class.new("eth0: flags=4163<UP,RUNNING>") }
        .to raise_error(Ifconf::MalformedBlockError, "no mtu value found in header line")
    end

    it "raises MalformedBlockError for empty string" do
      expect { described_class.new("") }
        .to raise_error(Ifconf::MalformedBlockError)
    end
  end
end
