require "ronin/support/text/patterns"

module Ifconf
  module Parsers
    # Parses the link/ether line of an ifconfig block into the appropriate LinkLayer subclass.
    class LinkLayerParser
      LINK_LINE_PATTERN = %r{\A\s*(ether|loop|link/ether)\b}
      ENCAP_PATTERN = /\(([^)]+)\)/
      TXQUEUE_PATTERN = /txqueuelen\s+(\d+)/

      def self.parse(block)
        link_line = block.find_line(LINK_LINE_PATTERN)

        return LinkLayer.build("Unknown", nil, extract_txqueuelen(block)) unless link_line

        encap = extract_encap_type(link_line)
        mac = extract_mac(link_line)
        txqueuelen = extract_txqueuelen(block)

        # If ether keyword present but MAC is corrupted
        if link_line.match?(/\bether\b/) && mac.nil?
          raise MalformedBlockError.new(
            "invalid MAC address on ether line",
            raw_text: link_line,
          )
        end

        LinkLayer.build(encap, mac, txqueuelen)
      end

      def self.extract_encap_type(line)
        match = line.match(ENCAP_PATTERN)
        match ? match[1] : "Ethernet"
      end

      def self.extract_mac(line)
        match = line.match(Ronin::Support::Text::Patterns::MAC_ADDR)
        return nil unless match

        MacAddress.parse(match[0])
      rescue InvalidMacAddress
        nil
      end

      def self.extract_txqueuelen(block)
        block.lines.each do |line|
          match = line.match(TXQUEUE_PATTERN)
          return match[1].to_i if match
        end
        nil
      end
    end
  end
end
