RSpec.describe Ifconf::MacAddress do
  describe ".parse" do
    it "parses a valid MAC" do
      mac = described_class.parse("08:00:27:4e:66:a1")
      expect(mac.octets).to eq("08:00:27:4e:66:a1")
    end

    it "lowercases uppercase octets" do
      mac = described_class.parse("08:00:27:4E:66:A1")
      expect(mac.octets).to eq("08:00:27:4e:66:a1")
    end

    it "raises InvalidMacAddress for invalid input" do
      expect { described_class.parse("not-a-mac") }.to raise_error(Ifconf::InvalidMacAddress)
    end

    it "includes raw_value and message in InvalidMacAddress" do
      expect { described_class.parse("not-a-mac") }.to raise_error(Ifconf::InvalidMacAddress) { |e|
        expect(e.raw_value).to eq("not-a-mac")
      }
    end

    it "raises for 5 octets" do
      expect { described_class.parse("08:00:27:4e:66") }.to raise_error(Ifconf::InvalidMacAddress)
    end

    it "raises for empty string" do
      expect { described_class.parse("") }.to raise_error(Ifconf::InvalidMacAddress)
    end
  end

  describe ".valid?" do
    it "returns true for valid MAC" do
      expect(described_class.valid?("08:00:27:4e:66:a1")).to be true
    end

    it "returns true for uppercase MAC" do
      expect(described_class.valid?("FF:FF:FF:FF:FF:FF")).to be true
    end

    it "returns false for invalid string" do
      expect(described_class.valid?("not-a-mac")).to be false
    end

    it "returns false for empty string" do
      expect(described_class.valid?("")).to be false
    end

    it "returns false for 5 octets" do
      expect(described_class.valid?("08:00:27:4e:66")).to be false
    end

    it "returns false for 7 octets" do
      expect(described_class.valid?("08:00:27:4e:66:a1:extra")).to be false
    end
  end

  describe ".extract_all" do
    it "extracts MACs from text" do
      text = "link/ether 08:00:27:4e:66:a1 brd ff:ff:ff:ff:ff:ff"
      results = described_class.extract_all(text)
      expect(results.length).to eq(2)
      expect(results.map(&:octets)).to contain_exactly("08:00:27:4e:66:a1", "ff:ff:ff:ff:ff:ff")
    end

    it "returns empty for no MACs" do
      expect(described_class.extract_all("no mac addresses here")).to be_empty
    end
  end

  describe "predicates" do
    it "ff:ff:ff:ff:ff:ff is broadcast" do
      expect(described_class.parse("ff:ff:ff:ff:ff:ff")).to be_broadcast
    end

    it "08:00:27:4e:66:a1 is not broadcast" do
      expect(described_class.parse("08:00:27:4e:66:a1")).not_to be_broadcast
    end

    it "01:00:5e:00:00:01 is multicast" do
      expect(described_class.parse("01:00:5e:00:00:01")).to be_multicast
    end

    it "08:00:27:4e:66:a1 is not multicast" do
      expect(described_class.parse("08:00:27:4e:66:a1")).not_to be_multicast
    end
  end

  describe "#vendor_prefix" do
    it "returns first 3 octets" do
      mac = described_class.parse("08:00:27:4e:66:a1")
      expect(mac.vendor_prefix).to eq("08:00:27")
    end
  end

  describe "equality" do
    it "considers case-insensitive MACs equal" do
      a = described_class.parse("08:00:27:4e:66:a1")
      b = described_class.parse("08:00:27:4E:66:A1")
      expect(a).to eq(b)
      expect(a.hash).to eq(b.hash)
    end

    it "is not equal for different MACs" do
      a = described_class.parse("08:00:27:4e:66:a1")
      b = described_class.parse("aa:bb:cc:dd:ee:ff")
      expect(a).not_to eq(b)
    end
  end

  it "is frozen after construction" do
    mac = described_class.parse("08:00:27:4e:66:a1")
    expect(mac).to be_frozen
  end
end
