# frozen_string_literal: true

RSpec.describe Ifconfig::SubnetMask do
  describe ".from_mask" do
    it "parses 255.255.255.0" do
      mask = described_class.from_mask("255.255.255.0")
      expect(mask.mask_string).to eq("255.255.255.0")
      expect(mask.prefix_length).to eq(24)
      expect(mask.version).to eq(:v4)
    end

    it "parses 255.0.0.0 to prefix 8" do
      mask = described_class.from_mask("255.0.0.0")
      expect(mask.prefix_length).to eq(8)
    end

    it "parses 255.255.255.252 to prefix 30" do
      expect(described_class.from_mask("255.255.255.252").prefix_length).to eq(30)
    end

    it "parses 255.255.255.128 to prefix 25" do
      expect(described_class.from_mask("255.255.255.128").prefix_length).to eq(25)
    end

    it "raises for non-contiguous mask" do
      expect { described_class.from_mask("255.0.255.0") }.to raise_error(
        Ifconfig::InvalidSubnetMask
      ) { |e|
        expect(e.raw_value).to eq("255.0.255.0")
        expect(e.message).to eq("invalid subnet mask: 255.0.255.0")
      }
    end
  end

  describe ".from_prefix" do
    it "converts prefix 24 to dotted" do
      mask = described_class.from_prefix(24, :v4)
      expect(mask.mask_string).to eq("255.255.255.0")
    end

    it "converts prefix 0" do
      expect(described_class.from_prefix(0, :v4).mask_string).to eq("0.0.0.0")
    end

    it "converts prefix 32" do
      expect(described_class.from_prefix(32, :v4).mask_string).to eq("255.255.255.255")
    end

    it "raises for prefix 33 v4" do
      expect { described_class.from_prefix(33, :v4) }.to raise_error(Ifconfig::InvalidSubnetMask)
    end

    it "raises for negative prefix" do
      expect { described_class.from_prefix(-1, :v4) }.to raise_error(Ifconfig::InvalidSubnetMask)
    end
  end

  describe "#wildcard" do
    it "returns 0.0.0.255 for prefix 24" do
      expect(described_class.from_prefix(24, :v4).wildcard).to eq("0.0.0.255")
    end
  end

  describe "#host_count" do
    it "returns 256 for prefix 24" do
      expect(described_class.from_prefix(24, :v4).host_count).to eq(256)
    end

    it "returns 4 for prefix 30" do
      expect(described_class.from_prefix(30, :v4).host_count).to eq(4)
    end

    it "returns 1 for prefix 32" do
      expect(described_class.from_prefix(32, :v4).host_count).to eq(1)
    end
  end

  describe "#to_cidr_suffix" do
    it "returns /24" do
      expect(described_class.from_prefix(24, :v4).to_cidr_suffix).to eq("/24")
    end
  end

  describe "equality" do
    it "from_mask equals from_prefix with same value" do
      a = described_class.from_mask("255.255.255.0")
      b = described_class.from_prefix(24, :v4)
      expect(a).to eq(b)
      expect(a.hash).to eq(b.hash)
    end
  end

  it "is frozen after construction" do
    expect(described_class.from_mask("255.255.255.0")).to be_frozen
  end
end
