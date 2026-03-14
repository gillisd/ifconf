# frozen_string_literal: true

RSpec.describe Ifconfig::Parsers::MaskConverter do
  describe ".dotted_to_prefix" do
    {
      "255.255.255.0" => 24,
      "255.255.0.0" => 16,
      "255.0.0.0" => 8,
      "255.255.255.252" => 30,
      "255.255.255.128" => 25,
      "255.255.255.255" => 32,
      "0.0.0.0" => 0
    }.each do |mask, prefix|
      it "converts #{mask} to #{prefix}" do
        expect(described_class.dotted_to_prefix(mask)).to eq(prefix)
      end
    end
  end

  describe ".prefix_to_dotted" do
    {
      24 => "255.255.255.0",
      16 => "255.255.0.0",
      8 => "255.0.0.0",
      0 => "0.0.0.0",
      32 => "255.255.255.255"
    }.each do |prefix, mask|
      it "converts #{prefix} to #{mask}" do
        expect(described_class.prefix_to_dotted(prefix)).to eq(mask)
      end
    end
  end

  describe ".hex_to_prefix" do
    {
      "0xffffff00" => 24,
      "0xffff0000" => 16,
      "0xff000000" => 8
    }.each do |hex, prefix|
      it "converts #{hex} to #{prefix}" do
        expect(described_class.hex_to_prefix(hex)).to eq(prefix)
      end
    end
  end

  describe ".hex_to_dotted" do
    {
      "0xffffff00" => "255.255.255.0",
      "0xffff0000" => "255.255.0.0"
    }.each do |hex, dotted|
      it "converts #{hex} to #{dotted}" do
        expect(described_class.hex_to_dotted(hex)).to eq(dotted)
      end
    end
  end

  describe ".wildcard" do
    {
      24 => "0.0.0.255",
      16 => "0.0.255.255",
      8 => "0.255.255.255",
      0 => "255.255.255.255",
      32 => "0.0.0.0"
    }.each do |prefix, wildcard|
      it "converts prefix #{prefix} to wildcard #{wildcard}" do
        expect(described_class.wildcard(prefix)).to eq(wildcard)
      end
    end
  end

  describe ".valid_mask?" do
    it "returns true for 255.255.255.0" do
      expect(described_class.valid_mask?("255.255.255.0")).to be true
    end

    it "returns false for non-contiguous 255.0.255.0" do
      expect(described_class.valid_mask?("255.0.255.0")).to be false
    end

    it "returns false for 255.255.255.1" do
      expect(described_class.valid_mask?("255.255.255.1")).to be false
    end
  end

  describe ".to_prefix" do
    it "dispatches dotted mask to dotted_to_prefix" do
      expect(described_class.to_prefix("255.255.255.0")).to eq(24)
    end

    it "dispatches hex mask to hex_to_prefix" do
      expect(described_class.to_prefix("0xffffff00")).to eq(24)
    end

    it "dispatches 0xff000000 to 8" do
      expect(described_class.to_prefix("0xff000000")).to eq(8)
    end
  end

  describe "round-trip" do
    [0, 8, 16, 24, 25, 30, 31, 32].each do |prefix|
      it "round-trips prefix #{prefix} through dotted and back" do
        dotted = described_class.prefix_to_dotted(prefix)
        result = described_class.dotted_to_prefix(dotted)
        expect(result).to eq(prefix)
      end
    end
  end
end
