module Ifconf
  module Parsers
    # Extracts the interface name, flags, and MTU from the first line of an ifconfig block.
    class HeaderLineParser
      FLAGS_PATTERN = /flags=(\d+)<([^>]*)>/
      MTU_PATTERN = /\bmtu\s+(\d+)/

      def self.parse(line)
        name = extract_name(line)
        raw_value = extract_flags_int(line)
        flag_names = extract_flag_names(line)
        mtu = extract_mtu(line)

        flags = InterfaceFlags.parse(raw_value, flag_names, mtu)
        [name, flags]
      end

      def self.extract_name(line)
        match = line.match(/\A(.+?):\s*flags=/)
        unless match
          raise MalformedBlockError.new(
            "no flags= pattern found in header line",
            raw_text: line,
          )
        end

        match[1]
      end

      def self.extract_flags_int(line)
        match = line.match(FLAGS_PATTERN)
        unless match
          raise MalformedBlockError.new(
            "no flags= pattern found in header line",
            raw_text: line,
          )
        end

        match[1].to_i
      end

      def self.extract_flag_names(line)
        match = line.match(FLAGS_PATTERN)
        return [] unless match

        names_str = match[2]
        return [] if names_str.empty?

        names_str.split(",")
      end

      def self.extract_mtu(line)
        match = line.match(MTU_PATTERN)
        unless match
          raise MalformedBlockError.new(
            "no mtu value found in header line",
            raw_text: line,
          )
        end

        match[1].to_i
      end
    end
  end
end
