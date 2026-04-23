RSpec.describe Ifconf::Parsers::RawTextSplitter do
  it "no longer exposes :detect_format (removed as dead code in issue a547d638)" do
    expect(described_class).not_to respond_to(:detect_format)
  end
end
