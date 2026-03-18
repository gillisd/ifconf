# frozen_string_literal: true

RSpec.describe Ifconfig::ParseError do
  describe ".build" do
    it "stores all fields" do
      err = described_class.build(
        raw: "???bogus: not_a_real_interface\n        this line has no recognizable fields",
        reason: "no flags= pattern found in header line",
        line: 0,
        severity: :error
      )
      expect(err.raw_fragment).to start_with("???bogus:")
      expect(err.reason).to eq("no flags= pattern found in header line")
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
    it "formats line 42" do
      err = described_class.build(raw: "x", reason: "no flags= pattern found in header line", line: 42)
      expect(err.message).to eq("line 42: no flags= pattern found in header line")
    end

    it "formats line 0" do
      err = described_class.build(raw: "x", reason: "no flags= pattern found in header line", line: 0)
      expect(err.message).to eq("line 0: no flags= pattern found in header line")
    end
  end

  describe "invariants" do
    it "raises for negative line_number" do
      expect {
        described_class.build(raw: "x", reason: "bad", line: -1)
      }.to raise_error(Ifconfig::Error)
    end

    it "raises for invalid severity" do
      expect {
        described_class.build(raw: "x", reason: "bad", line: 0, severity: :fatal)
      }.to raise_error(Ifconfig::Error)
    end

    it "raises for empty reason" do
      expect {
        described_class.build(raw: "x", reason: "", line: 0)
      }.to raise_error(Ifconfig::Error)
    end
  end

  it "is frozen after construction" do
    err = described_class.build(raw: "x", reason: "bad", line: 0)
    expect(err).to be_frozen
  end
end
