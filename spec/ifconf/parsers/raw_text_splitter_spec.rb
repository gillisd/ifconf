RSpec.describe Ifconf::Parsers::RawTextSplitter do
  describe ".split" do
    context "with full_output" do
      let(:blocks) { described_class.split(Fixtures::FULL_OUTPUT) }

      it "produces exactly 3 blocks" do
        expect(blocks.length).to eq(3)
      end

      it "block 0 starts at line 0" do
        expect(blocks[0].start_line).to eq(0)
      end

      it "block 0 has eth0 header" do
        expect(blocks[0].header_line).to start_with("eth0: flags=4163")
      end

      it "block 0 has 9 lines" do
        expect(blocks[0].lines.length).to eq(9)
      end

      it "block 1 starts at correct line with lo header" do
        expect(blocks[1].header_line).to start_with("lo: flags=73")
        expect(blocks[1].lines.length).to eq(8)
      end

      it "block 2 starts at correct line with enp0s8 header" do
        expect(blocks[2].header_line).to start_with("enp0s8: flags=4098")
        expect(blocks[2].lines.length).to eq(6)
      end
    end

    context "with eth0_block" do
      it "produces exactly 1 block" do
        blocks = described_class.split(Fixtures::ETH0_BLOCK)
        expect(blocks.length).to eq(1)
      end
    end

    context "with empty string" do
      let(:empty_input) { "" }

      it "produces 0 blocks" do
        expect(described_class.split(empty_input)).to be_empty
      end
    end

    context "with whitespace only" do
      it "produces 0 blocks" do
        expect(described_class.split("   \n  \n  ")).to be_empty
      end
    end

    context "with 3 blank lines between blocks" do
      it "produces 2 blocks" do
        input = "#{Fixtures::ETH0_BLOCK}\n\n\n#{Fixtures::LO_BLOCK}"
        blocks = described_class.split(input)
        expect(blocks.length).to eq(2)
      end
    end

    context "with leading blank line" do
      it "produces 1 block with correct header" do
        input = "\n#{Fixtures::ETH0_BLOCK}"
        blocks = described_class.split(input)
        expect(blocks.length).to eq(1)
        expect(blocks[0].header_line).to start_with("eth0:")
      end
    end

    context "with trailing newlines" do
      it "produces 1 block" do
        input = "#{Fixtures::ETH0_BLOCK}\n\n\n"
        blocks = described_class.split(input)
        expect(blocks.length).to eq(1)
      end
    end
  end

  describe "RawBlock methods" do
    let(:blocks) { described_class.split(Fixtures::FULL_OUTPUT) }
    let(:block0) { blocks[0] }

    it "#raw starts with eth0 and ends with collisions 0" do
      expect(block0.raw).to start_with("eth0: flags=4163")
      expect(block0.raw).to end_with("collisions 0")
    end

    it "#header_line returns the first line" do
      expect(block0.header_line).to eq("eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500")
    end

    it "#body_lines has 8 elements" do
      expect(block0.body_lines.length).to eq(8)
      expect(block0.body_lines.first).to include("inet 192.168.1.42")
    end

    it "#find_line matches inet but not inet6" do
      line = block0.find_line(/\binet\b(?!6)/)
      expect(line).to include("inet 192.168.1.42")
    end

    it "#find_line returns nil for nonexistent pattern" do
      expect(block0.find_line(/nonexistent/)).to be_nil
    end

    describe "#find_lines" do
      let(:inet6_lines) { block0.find_lines(/inet6/) }

      it "matches 2 inet6 lines" do
        expect(inet6_lines.length).to eq(2)
      end

      it "includes link-local and global addresses" do
        expect(inet6_lines[0]).to include("fe80::a00:27ff:fe4e:66a1")
        expect(inet6_lines[1]).to include("2001:db8::1")
      end
    end
  end
end
