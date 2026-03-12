# frozen_string_literal: true

require "ronin/support/network/ip"
require "ronin/support/network/exceptions"

module Ifconfig
  module Parsers
    class Ipv6LineParser
      INET6_PATTERN = /\binet6\b/
      SCOPE_PATTERN = /scopeid\s+0x[0-9a-f]+<(\w+)>/i
      PREFIXLEN_PATTERN = /\bprefixlen\s+(\d+)/

      KNOWN_SCOPES = Set[:link, :global, :host].freeze

      def self.parse(block)
        lines = block.find_lines(INET6_PATTERN)
        lines.map { |line| parse_line(line) }
      end

      def self.parse_line(line)
        address = extract_address(line)
        prefix = extract_prefix_length(line)
        scope = extract_scope(line, address)
        Ipv6Config.build(addr: address, prefix: prefix, scope: scope)
      rescue Ronin::Support::Network::InvalidIP => e
        raise MalformedBlockError.new(e.message, raw_text: line)
      end

      def self.extract_address(line)
        match = line.match(/\binet6\s+(\S+)/)
        match[1]
      end

      def self.extract_prefix_length(line)
        match = line.match(PREFIXLEN_PATTERN)
        raise MalformedBlockError.new(
          "no prefixlen found in inet6 line",
          raw_text: line
        ) unless match

        match[1].to_i
      end

      def self.extract_scope(line, address_str)
        match = line.match(SCOPE_PATTERN)
        if match
          scope_sym = match[1].downcase.to_sym
          return scope_sym if KNOWN_SCOPES.include?(scope_sym)
        end

        # Derive from address
        ip = Ronin::Support::Network::IP.new(address_str)
        Ipv6Config.derive_scope(ip)
      end
    end
  end
end
