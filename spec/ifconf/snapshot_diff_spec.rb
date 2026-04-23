RSpec.describe Ifconf::SnapshotDiff do
  let(:eth0) { build_eth0 }
  let(:lo) { build_lo }

  describe ".new" do
    let(:diff) { described_class.new(added: [eth0], removed: [lo], changed: []) }

    it "freezes the added collection" do
      expect(diff.added).to be_frozen
    end

    it "freezes the removed collection" do
      expect(diff.removed).to be_frozen
    end

    it "freezes the changed collection" do
      expect(diff.changed).to be_frozen
    end
  end

  describe "#empty?" do
    it "returns true when there are no added, removed, or changed entries" do
      expect(described_class.new(added: [], removed: [], changed: [])).to be_empty
    end

    it "returns false when any collection has an entry" do
      expect(described_class.new(added: [eth0], removed: [], changed: [])).not_to be_empty
    end
  end
end
