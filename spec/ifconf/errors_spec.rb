RSpec.describe "Exception hierarchy" do
  describe Ifconf::Error do
    it "inherits from StandardError" do
      expect(described_class).to be < StandardError
    end
  end

  describe Ifconf::MalformedBlockError do
    it "inherits from Ifconf::Error" do
      expect(described_class).to be < Ifconf::Error
    end

    context "when initialized with raw_text and line_number" do
      let(:err) { described_class.new("bad", raw_text: "raw_data", line_number: 5) }

      it "carries raw_text and line_number" do
        expect(err.raw_text).to eq("raw_data")
        expect(err.line_number).to eq(5)
      end

      it "carries the message" do
        expect(err.message).to eq("bad")
      end
    end
  end

  describe Ifconf::InvalidMacAddress do
    it "inherits from Ifconf::Error" do
      expect(described_class).to be < Ifconf::Error
    end

    it "formats message from raw_value" do
      err = described_class.new("not-a-mac")
      expect(err.raw_value).to eq("not-a-mac")
      expect(err.message).to eq("invalid MAC address: not-a-mac")
    end
  end

  describe Ifconf::InvalidSubnetMask do
    it "inherits from Ifconf::Error" do
      expect(described_class).to be < Ifconf::Error
    end

    it "formats message from raw_value" do
      err = described_class.new("255.0.255.0")
      expect(err.raw_value).to eq("255.0.255.0")
      expect(err.message).to eq("invalid subnet mask: 255.0.255.0")
    end
  end

  describe Ifconf::InvalidInterfaceName do
    it "inherits from Ifconf::Error" do
      expect(described_class).to be < Ifconf::Error
    end

    it "formats message from raw_value" do
      err = described_class.new("eth 0")
      expect(err.raw_value).to eq("eth 0")
      expect(err.message).to eq("invalid interface name: eth 0")
    end
  end
end
