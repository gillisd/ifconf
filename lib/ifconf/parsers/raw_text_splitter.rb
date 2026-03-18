module Ifconf
  module Parsers
    # Represents a single interface block of raw ifconfig text with its starting line number.
    class RawBlock
      attr_reader :start_line, :lines

      def initialize(start_line, lines)
        @start_line = start_line
        @lines = lines.freeze
        freeze
      end

      def raw
        @lines.join("\n")
      end

      def header_line
        @lines.first
      end

      def body_lines
        @lines[1..]
      end

      def find_line(pattern)
        @lines.find { |l| l.match?(pattern) }
      end

      def find_lines(pattern)
        @lines.grep(pattern)
      end

      def empty?
        @lines.empty?
      end
    end

    # Splits raw ifconfig output into individual RawBlock instances, one per interface.
    class RawTextSplitter
      def self.split(raw)
        return [] if raw.nil? || raw.strip.empty?

        accumulator = BlockAccumulator.new
        raw.split("\n", -1).each_with_index do |line, idx|
          accumulator.process_line(line, idx)
        end
        accumulator.finalize
      end

      def self.detect_format(raw)
        raw.include?("flags=") ? :linux : :bsd
      end
    end

    # Accumulates lines into RawBlock instances during ifconfig text splitting.
    class BlockAccumulator
      def initialize
        @blocks = []
        @current_lines = []
        @current_start = nil
      end

      def process_line(line, idx)
        if line.strip.empty?
          flush_current_block
        elsif /\A\S/.match?(line)
          start_new_block(line, idx)
        elsif !@current_lines.empty?
          @current_lines << line
        end
      end

      def finalize
        flush_current_block
        @blocks
      end

      private

      def flush_current_block
        return if @current_lines.empty?

        @blocks << RawBlock.new(@current_start, @current_lines)
        @current_lines = []
        @current_start = nil
      end

      def start_new_block(line, idx)
        flush_current_block
        @current_start = idx
        @current_lines << line
      end
    end
  end
end
