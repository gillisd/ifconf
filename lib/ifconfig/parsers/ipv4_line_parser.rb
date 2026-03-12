# frozen_string_literal: true

require "ronin/support/network/exceptions"

module Ifconfig
  module Parsers
    class Ipv4LineParser
      INET_PATTERN = /\binet\b(?!6)/

      def self.parse(block)
        line = block.find_line(INET_PATTERN)
        return nil unless line

        address    = extract_address(line)
        netmask    = extract_netmask(line)
        broadcast  = extract_broadcast(line)
        prefix     = MaskConverter.dotted_to_prefix(netmask)

        Ipv4Config.build(addr: address, prefix: prefix, bcast: broadcast)
      rescue Ronin::Support::Network::InvalidIP => e
        raise MalformedBlockError.new(e.message, raw_text: line)
      end

      def self.extract_address(line)
        match = line.match(/\binet\s+(\S+)/)
        match[1]
      end

      def self.extract_netmask(line)
        match = line.match(/\bnetmask\s+(\S+)/)
        raise MalformedBlockError.new(
          "no netmask found in inet line",
          raw_text: line
        ) unless match

        match[1]
      end

      def self.extract_broadcast(line)
        match = line.match(/\bbroadcast\s+(\S+)/)
        match ? match[1] : nil
      end
    end
  end
end
