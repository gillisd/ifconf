module Ifconf
  module Parsers
    # Frozen value object wrapping a single inet6 line from an ifconfig block.
    # Extracts the IPv6 address (zone ID stripped), prefix length, and scope_id.
    class Ipv6Line
      SCOPE_PATTERN = /scopeid\s+0x[0-9a-f]+<(\w+)>/i
      PREFIXLEN_PATTERN = /\bprefixlen\s+(\d+)/
      KNOWN_SCOPES = Set[:link, :global, :host].freeze

      attr_reader :address, :prefix_length, :scope_id

      def initialize(line)
        @address = extract_address(line)
        @prefix_length = extract_prefix_length(line)
        @scope_id = extract_scope_id(line)
        freeze
      end

      private

      def extract_address(line)
        match = line.match(/\binet6\s+(\S+)/)
        raw = match[1]
        raw.sub(/%.*/, "")
      end

      def extract_prefix_length(line)
        match = line.match(PREFIXLEN_PATTERN)
        raise MalformedBlockError.new("no prefixlen found in inet6 line", raw_text: line) unless match

        match[1].to_i
      end

      def extract_scope_id(line)
        match = line.match(SCOPE_PATTERN)
        return nil unless match

        scope_sym = match[1].downcase.to_sym
        KNOWN_SCOPES.include?(scope_sym) ? scope_sym : nil
      end
    end
  end
end
