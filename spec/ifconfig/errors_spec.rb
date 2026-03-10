# frozen_string_literal: true

RSpec.describe "Exception hierarchy" do
  describe Ifconfig::Error do
    it "inherits from StandardError" do
      expect(Ifconfig::Error).to be < StandardError
    end
  end

  describe Ifconfig::MalformedBlockError do
    it "inherits from Ifconfig::Error" do
      expect(Ifconfig::MalformedBlockError).to be < Ifconfig::Error
    end

    it "carries raw_text and line_number" do
      err = Ifconfig::MalformedBlockError.new("bad", raw_text: "raw_data", line_number: 5)
      expect(err.raw_text).to eq("raw_data")
      expect(err.line_number).to eq(5)
      expect(err.message).to eq("bad")
    end
  end

  describe Ifconfig::InvalidMacAddress do
    it "inherits from Ifconfig::Error" do
      expect(Ifconfig::InvalidMacAddress).to be < Ifconfig::Error
    end

    it "formats message from raw_value" do
      err = Ifconfig::InvalidMacAddress.new("not-a-mac")
      expect(err.raw_value).to eq("not-a-mac")
      expect(err.message).to eq("invalid MAC address: not-a-mac")
    end
  end

  describe Ifconfig::InvalidIpAddress do
    it "inherits from Ifconfig::Error" do
      expect(Ifconfig::InvalidIpAddress).to be < Ifconfig::Error
    end

    it "formats message from raw_value" do
      err = Ifconfig::InvalidIpAddress.new("999.999.999.999")
      expect(err.raw_value).to eq("999.999.999.999")
      expect(err.message).to eq("invalid IP address: 999.999.999.999")
    end
  end

  describe Ifconfig::InvalidSubnetMask do
    it "inherits from Ifconfig::Error" do
      expect(Ifconfig::InvalidSubnetMask).to be < Ifconfig::Error
    end

    it "formats message from raw_value" do
      err = Ifconfig::InvalidSubnetMask.new("255.0.255.0")
      expect(err.raw_value).to eq("255.0.255.0")
      expect(err.message).to eq("invalid subnet mask: 255.0.255.0")
    end
  end

  describe Ifconfig::InvalidInterfaceName do
    it "inherits from Ifconfig::Error" do
      expect(Ifconfig::InvalidInterfaceName).to be < Ifconfig::Error
    end

    it "formats message from raw_value" do
      err = Ifconfig::InvalidInterfaceName.new("eth 0")
      expect(err.raw_value).to eq("eth 0")
      expect(err.message).to eq("invalid interface name: eth 0")
    end
  end
end
