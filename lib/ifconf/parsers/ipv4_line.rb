module Ifconf
  module Parsers
    # Frozen value object wrapping a single inet line from an ifconfig block.
    # Extracts the IPv4 address, netmask, CIDR prefix, and optional broadcast.
    class Ipv4Line
      attr_reader :address, :netmask, :prefix, :broadcast

      def initialize(line)
        @address = extract_address(line)
        @netmask = extract_netmask(line)
        @prefix = MaskConverter.to_prefix(@netmask)
        @broadcast = extract_broadcast(line)
        freeze
      end

      private

      def extract_address(line)
        match = line.match(/\binet\s+(\S+)/)
        match[1]
      end

      def extract_netmask(line)
        match = line.match(/\bnetmask\s+(\S+)/)
        raise MalformedBlockError.new("no netmask found in inet line", raw_text: line) unless match

        match[1]
      end

      def extract_broadcast(line)
        match = line.match(/\bbroadcast\s+(\S+)/)
        match&.then { match[1] }
      end
    end
  end
end
