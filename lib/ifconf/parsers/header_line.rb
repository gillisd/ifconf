module Ifconf
  module Parsers
    # Frozen value object wrapping the first line of an ifconfig block.
    # Extracts the interface name, flags bitmask, flag names, and MTU.
    class HeaderLine
      FLAGS_PATTERN = /flags=(\d+)<([^>]*)>/
      MTU_PATTERN = /\bmtu\s+(\d+)/
      NAME_PATTERN = /\A(.+?):\s*flags=/

      attr_reader :name, :flags_int, :flag_names, :mtu

      def initialize(line)
        @name = extract_name(line)
        @flags_int = extract_flags_int(line)
        @flag_names = extract_flag_names(line)
        @mtu = extract_mtu(line)
        freeze
      end

      private

      def extract_name(line)
        match = line.match(NAME_PATTERN)
        raise MalformedBlockError.new("no flags= pattern found in header line", raw_text: line) unless match

        match[1]
      end

      def extract_flags_int(line)
        match = line.match(FLAGS_PATTERN)
        raise MalformedBlockError.new("no flags= pattern found in header line", raw_text: line) unless match

        match[1].to_i
      end

      def extract_flag_names(line)
        match = line.match(FLAGS_PATTERN)
        return [] unless match

        names_str = match[2]
        names_str.empty? ? [] : names_str.split(",")
      end

      def extract_mtu(line)
        match = line.match(MTU_PATTERN)
        raise MalformedBlockError.new("no mtu value found in header line", raw_text: line) unless match

        match[1].to_i
      end
    end
  end
end
