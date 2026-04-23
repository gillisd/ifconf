require "ronin/support/text/patterns"

module Ifconf
  # Immutable value object representing a validated IEEE 802 MAC address.
  class MacAddress
    include PatternMatchable

    MAC_PATTERN = /\A[0-9a-f]{2}(:[0-9a-f]{2}){5}\z/i

    attr_reader :octets

    def self.parse(raw)
      raise InvalidMacAddress, raw unless valid?(raw)

      new(raw.downcase)
    end

    def self.valid?(raw)
      raw.is_a?(String) && raw.match?(MAC_PATTERN)
    end

    def self.extract_all(text)
      text.scan(Ronin::Support::Text::Patterns::MAC_ADDR).map { |m| parse(m) }
    end

    def initialize(octets)
      @octets = octets
      freeze
    end

    def octets_array
      @octets.split(":")
    end

    def vendor_prefix
      octets_array[0..2].join(":")
    end

    def broadcast?
      @octets == "ff:ff:ff:ff:ff:ff"
    end

    def multicast?
      Integer(octets_array[0], 16).allbits?(0x01)
    end

    def locally_administered?
      Integer(octets_array[0], 16).allbits?(0x02)
    end

    def to_s
      @octets
    end

    def to_h
      {
        octets: @octets,
        vendor_prefix: vendor_prefix,
        broadcast: broadcast?,
        multicast: multicast?,
        locally_administered: locally_administered?,
      }
    end

    def ==(other)
      other.is_a?(MacAddress) && @octets == other.octets
    end

    alias eql? ==

    def hash
      @octets.hash
    end
  end
end
