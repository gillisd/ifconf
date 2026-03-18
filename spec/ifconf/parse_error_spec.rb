RSpec.describe Ifconf::ParseError do
  let(:bogus_raw) { "???bogus: not_a_real_interface\n        this line has no recognizable fields" }
  let(:header_reason) { "no flags= pattern found in header line" }

  describe ".build" do
    let(:err) { described_class.build(raw: bogus_raw, reason: header_reason, line: 0, severity: :error) }

    it "stores raw_fragment and reason" do
      expect(err.raw_fragment).to start_with("???bogus:")
      expect(err.reason).to eq(header_reason)
    end

    it "stores line_number and severity" do
      expect(err.line_number).to eq(0)
      expect(err.severity).to eq(:error)
    end

    it "defaults severity to :error" do
      err = described_class.build(raw: "x", reason: "bad", line: 0)
      expect(err.severity).to eq(:error)
    end
  end

  describe "predicates" do
    it "warning severity" do
      err = described_class.build(raw: "x", reason: "bad", line: 0, severity: :warning)
      expect(err).to be_warning
      expect(err).not_to be_error
    end

    it "error severity" do
      err = described_class.build(raw: "x", reason: "bad", line: 0, severity: :error)
      expect(err).to be_error
      expect(err).not_to be_warning
    end
  end

  describe "#message" do
    let(:parse_line) { 42 }

    it "formats with line number" do
      err = described_class.build(raw: "x", reason: header_reason, line: parse_line)
      expect(err.message).to eq("line #{parse_line}: #{header_reason}")
    end

    it "formats line 0" do
      err = described_class.build(raw: "x", reason: header_reason, line: 0)
      expect(err.message).to eq("line 0: #{header_reason}")
    end
  end

  describe "invariants" do
    it "raises for negative line_number" do
      expect {
        described_class.build(raw: "x", reason: "bad", line: -1)
      }.to raise_error(Ifconf::Error)
    end

    it "raises for invalid severity" do
      expect {
        described_class.build(raw: "x", reason: "bad", line: 0, severity: :fatal)
      }.to raise_error(Ifconf::Error)
    end

    it "raises for empty reason" do
      expect {
        described_class.build(raw: "x", reason: "", line: 0)
      }.to raise_error(Ifconf::Error)
    end
  end

  it "is frozen after construction" do
    err = described_class.build(raw: "x", reason: "bad", line: 0)
    expect(err).to be_frozen
  end
end
