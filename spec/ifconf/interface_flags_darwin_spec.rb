RSpec.describe Ifconf::InterfaceFlags do
  describe "macOS flags" do
    it "accepts mtu 0" do
      flags = described_class.parse(8802, %w[BROADCAST SIMPLEX MULTICAST], 0)
      expect(flags.mtu).to eq(0)
    end

    it "recognizes SMART and SIMPLEX as known flags" do
      expect {
        described_class.parse(8863, %w[UP BROADCAST SMART RUNNING SIMPLEX MULTICAST], 1500)
      }.not_to output.to_stderr
    end
  end
end
