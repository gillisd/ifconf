RSpec.describe Ifconf::PatternMatchable do
  let(:including_class) do
    Class.new do
      include Ifconf::PatternMatchable

      def to_h = { name: "eth0", mtu: 1500 }
    end
  end

  let(:instance) { including_class.new }

  describe "#deconstruct_keys" do
    it "returns the full to_h hash when called with nil" do
      expect(instance.deconstruct_keys(nil)).to eq(name: "eth0", mtu: 1500)
    end

    it "returns only the requested keys when given an array" do
      expect(instance.deconstruct_keys([:name])).to eq(name: "eth0")
    end

    it "silently drops keys that are not in to_h" do
      expect(instance.deconstruct_keys(%i[name missing])).to eq(name: "eth0")
    end
  end
end
