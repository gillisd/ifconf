require "ronin/support/text/patterns"

module Ifconf
  module Parsers
    # Frozen value object wrapping the link layer data from an ifconfig block.
    # Searches the block for an ether/loop line and txqueuelen.
    # Exposes the raw encapsulation name, MAC string, and TX queue length.
    class LinkLayerLine
      LINK_LINE_PATTERN = %r{\A\s*(ether|loop|link/ether)\b}
      ETHER_KEYWORD_PATTERN = /\bether\b/
      ENCAP_PATTERN = /\(([^)]+)\)/
      TXQUEUE_PATTERN = /txqueuelen\s+(\d+)/

      attr_reader :encapsulation, :mac, :tx_queue_len

      def initialize(block)
        link_line = block.find_line(LINK_LINE_PATTERN)
        @tx_queue_len = extract_txqueuelen(block)
        extract_link_fields(link_line)
        freeze
      end

      private

      def extract_link_fields(link_line)
        if link_line
          @encapsulation = extract_encap_type(link_line)
          @mac = extract_mac(link_line)
          validate_mac(link_line)
        else
          @encapsulation = "Unknown"
          @mac = nil
        end
      end

      def extract_encap_type(line)
        match = line.match(ENCAP_PATTERN)
        match ? match[1] : "Ethernet"
      end

      def extract_mac(line)
        match = line.match(Ronin::Support::Text::Patterns::MAC_ADDR)
        match&.then { match[0] }
      end

      def validate_mac(line)
        return unless line.match?(ETHER_KEYWORD_PATTERN) && @mac.nil?

        raise MalformedBlockError.new("invalid MAC address on ether line", raw_text: line)
      end

      def extract_txqueuelen(block)
        block.lines.each do |line|
          match = line.match(TXQUEUE_PATTERN)
          return match[1].to_i if match
        end
        nil
      end
    end
  end
end
