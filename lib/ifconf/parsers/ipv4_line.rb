module Ifconf
  module Parsers
    # Frozen value object wrapping a single inet line from an ifconfig block.
    # Extracts the IPv4 address, netmask, CIDR prefix, and optional broadcast.
    class Ipv4Line
      INET_PATTERN = /\binet\b(?!6)/
      INET_ADDRESS_PATTERN = /\binet\s+(\S+)/
      NETMASK_PATTERN = /\bnetmask\s+(\S+)/
      BROADCAST_PATTERN = /\bbroadcast\s+(\S+)/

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
        case line.match(INET_ADDRESS_PATTERN)
        in [address, *] then address
        end
      end

      def extract_netmask(line)
        case line.match(NETMASK_PATTERN)
        in nil then raise MalformedBlockError.new("no netmask found in inet line", raw_text: line)
        in [netmask, *] then netmask
        end
      end

      def extract_broadcast(line)
        case line.match(BROADCAST_PATTERN)
        in nil then nil
        in [broadcast, *] then broadcast
        end
      end
    end
  end
end
