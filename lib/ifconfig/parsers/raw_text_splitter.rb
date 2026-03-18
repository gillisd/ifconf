# frozen_string_literal: true

module Ifconfig
  module Parsers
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
        @lines.select { |l| l.match?(pattern) }
      end

      def empty?
        @lines.empty?
      end
    end

    class RawTextSplitter
      def self.split(raw)
        return [] if raw.nil? || raw.strip.empty?

        all_lines = raw.split("\n", -1)
        blocks = []
        current_lines = []
        current_start = nil

        all_lines.each_with_index do |line, idx|
          if line.strip.empty?
            # Blank line: flush current block if any
            unless current_lines.empty?
              blocks << RawBlock.new(current_start, current_lines)
              current_lines = []
              current_start = nil
            end
          elsif line =~ /\A\S/
            # Non-whitespace at column 0: start of new block
            unless current_lines.empty?
              blocks << RawBlock.new(current_start, current_lines)
              current_lines = []
            end
            current_start = idx
            current_lines << line
          else
            # Continuation line (indented)
            current_lines << line unless current_lines.empty?
          end
        end

        blocks << RawBlock.new(current_start, current_lines) unless current_lines.empty?
        blocks
      end

      def self.detect_format(raw)
        raw.include?("flags=") ? :linux : :bsd
      end
    end
  end
end
