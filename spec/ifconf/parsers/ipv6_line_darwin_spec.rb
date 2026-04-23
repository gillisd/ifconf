RSpec.describe Ifconf::Parsers::Ipv6Line do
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
end
