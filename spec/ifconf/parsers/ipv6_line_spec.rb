RSpec.describe Ifconf::Parsers::Ipv6Line do
  describe "link-local with scopeid" do
    subject { described_class.new("        inet6 fe80::a00:27ff:fe4e:66a1  prefixlen 64  scopeid 0x20<link>") }

    it { expect(subject.address).to eq("fe80::a00:27ff:fe4e:66a1") }
    it { expect(subject.prefix_length).to eq(64) }
    it { expect(subject.scope).to eq(:link) }
    it { expect(subject).to be_frozen }
  end

  describe "global with scopeid" do
    subject { described_class.new("        inet6 2001:db8::1  prefixlen 64  scopeid 0x0<global>") }

    it { expect(subject.address).to eq("2001:db8::1") }
    it { expect(subject.prefix_length).to eq(64) }
    it { expect(subject.scope).to eq(:global) }
  end

  describe "host with scopeid" do
    subject { described_class.new("        inet6 ::1  prefixlen 128  scopeid 0x10<host>") }

    it { expect(subject.address).to eq("::1") }
    it { expect(subject.prefix_length).to eq(128) }
    it { expect(subject.scope).to eq(:host) }
  end

  describe "scope derived from address when scopeid absent" do
    it "derives :link for fe80::" do
      line = described_class.new("        inet6 fe80::1  prefixlen 64")
      expect(line.scope).to eq(:link)
    end

    it "derives :global for 2001:db8::" do
      line = described_class.new("        inet6 2001:db8::1  prefixlen 64")
      expect(line.scope).to eq(:global)
    end

    it "derives :host for ::1" do
      line = described_class.new("        inet6 ::1  prefixlen 128")
      expect(line.scope).to eq(:host)
    end
  end

  describe "unrecognized scopeid falls back to address derivation" do
    subject { described_class.new("        inet6 fe80::1  prefixlen 64  scopeid 0x40<site>") }

    it { expect(subject.scope).to eq(:link) }
  end

  describe "zone ID stripping" do
    it "strips macOS zone ID from address" do
      line = described_class.new("\tinet6 fe80::1c9a:5bff:fe12:3456%en0 prefixlen 64 secured scopeid 0x6")
      expect(line.address).to eq("fe80::1c9a:5bff:fe12:3456")
    end

    it "strips lo0 zone ID" do
      line = described_class.new("\tinet6 fe80::1%lo0 prefixlen 64 scopeid 0x1")
      expect(line.address).to eq("fe80::1")
    end
  end

  describe "scope is never nil" do
    it "always returns a symbol" do
      line = described_class.new("        inet6 fe80::1  prefixlen 64")
      expect(line.scope).to be_a(Symbol)
    end
  end

  describe "error cases" do
    it "raises MalformedBlockError when prefixlen is missing" do
      expect { described_class.new("        inet6 fe80::1  scopeid 0x20<link>") }
        .to raise_error(Ifconf::MalformedBlockError, "no prefixlen found in inet6 line")
    end
  end
end
