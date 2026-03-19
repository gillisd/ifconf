RSpec.describe Ifconf::Parsers::Ipv4Line do
  describe "eth0 inet line" do
    subject { described_class.new("        inet 192.168.1.42  netmask 255.255.255.0  broadcast 192.168.1.255") }

    it { expect(subject.address).to eq("192.168.1.42") }
    it { expect(subject.netmask).to eq("255.255.255.0") }
    it { expect(subject.prefix).to eq(24) }
    it { expect(subject.broadcast).to eq("192.168.1.255") }
    it { expect(subject).to be_frozen }
  end

  describe "lo inet line" do
    subject { described_class.new("        inet 127.0.0.1  netmask 255.0.0.0") }

    it { expect(subject.address).to eq("127.0.0.1") }
    it { expect(subject.netmask).to eq("255.0.0.0") }
    it { expect(subject.prefix).to eq(8) }
    it { expect(subject.broadcast).to be_nil }
  end

  describe "no broadcast" do
    subject { described_class.new("        inet 10.0.0.1  netmask 255.255.255.0") }

    it { expect(subject.address).to eq("10.0.0.1") }
    it { expect(subject.prefix).to eq(24) }
    it { expect(subject.broadcast).to be_nil }
  end

  describe "macOS hex netmask" do
    subject { described_class.new("\tinet 192.168.1.5 netmask 0xffffff00 broadcast 192.168.1.255") }

    it { expect(subject.address).to eq("192.168.1.5") }
    it { expect(subject.netmask).to eq("0xffffff00") }
    it { expect(subject.prefix).to eq(24) }
    it { expect(subject.broadcast).to eq("192.168.1.255") }
  end

  describe "macOS loopback hex netmask" do
    subject { described_class.new("\tinet 127.0.0.1 netmask 0xff000000") }

    it { expect(subject.address).to eq("127.0.0.1") }
    it { expect(subject.netmask).to eq("0xff000000") }
    it { expect(subject.prefix).to eq(8) }
    it { expect(subject.broadcast).to be_nil }
  end

  describe "error cases" do
    it "raises MalformedBlockError when netmask is missing" do
      expect { described_class.new("        inet 192.168.1.42  broadcast 192.168.1.255") }
        .to raise_error(Ifconf::MalformedBlockError, "no netmask found in inet line")
    end
  end
end
