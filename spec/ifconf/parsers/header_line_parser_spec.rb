RSpec.describe Ifconf::Parsers::HeaderLineParser do
  describe ".parse" do
    describe "eth0 header" do
      let(:name_and_flags) { described_class.parse("eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500") }
      let(:name) { name_and_flags[0] }
      let(:flags) { name_and_flags[1] }

      it "parses name and raw_value" do
        expect(name).to eq("eth0")
        expect(flags.raw_value).to eq(4163)
      end

      it "parses flags and mtu" do
        expect(flags.flags).to eq(Set[:up, :broadcast, :running, :multicast])
        expect(flags.mtu).to eq(1500)
      end
    end

    describe "lo header" do
      let(:name_and_flags) { described_class.parse("lo: flags=73<UP,LOOPBACK,RUNNING>  mtu 65536") }
      let(:name) { name_and_flags[0] }
      let(:flags) { name_and_flags[1] }

      it "parses name and raw_value" do
        expect(name).to eq("lo")
        expect(flags.raw_value).to eq(73)
      end

      it "parses flags and mtu" do
        expect(flags.flags).to eq(Set[:up, :loopback, :running])
        expect(flags.mtu).to eq(65_536)
      end
    end

    it "parses enp0s8 header" do
      name, flags = described_class.parse("enp0s8: flags=4098<BROADCAST,MULTICAST>  mtu 1500")
      expect(name).to eq("enp0s8")
      expect(flags.flags).to eq(Set[:broadcast, :multicast])
    end

    it "handles sub-interface name br0:1" do
      name, _flags = described_class.parse("br0:1: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500")
      expect(name).to eq("br0:1")
    end

    it "handles trailing newline" do
      name, flags = described_class.parse("eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500\n")
      expect(name).to eq("eth0")
      expect(flags.mtu).to eq(1500)
    end

    describe "empty angle brackets" do
      let(:name_and_flags) { described_class.parse("eth0: flags=4163<>  mtu 1500") }

      it "parses name" do
        expect(name_and_flags[0]).to eq("eth0")
      end

      it "has empty flags and correct mtu" do
        expect(name_and_flags[1].flags).to be_empty
        expect(name_and_flags[1].mtu).to eq(1500)
      end
    end
  end

  describe "error cases" do
    it "raises for garbage line with correct message" do
      expect { described_class.parse("garbage line with no structure") }
        .to raise_error(Ifconf::MalformedBlockError, "no flags= pattern found in header line")
    end

    it "includes raw_text in garbage line error" do
      described_class.parse("garbage line with no structure")
    rescue Ifconf::MalformedBlockError => e
      expect(e.raw_text).to eq("garbage line with no structure")
    end

    it "raises for missing mtu" do
      expect { described_class.parse("eth0: flags=4163<UP,RUNNING>") }
        .to raise_error(Ifconf::MalformedBlockError, "no mtu value found in header line")
    end

    it "raises for empty string" do
      expect { described_class.parse("") }
        .to raise_error(Ifconf::MalformedBlockError)
    end
  end
end
