# frozen_string_literal: true

require "ronin/support/text/patterns"

module Ifconfig
  class MacAddress
    MAC_PATTERN = /\A[0-9a-f]{2}(:[0-9a-f]{2}){5}\z/i

    attr_reader :octets

    def initialize(octets)
      @octets = octets
      freeze
    end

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
      (Integer(octets_array[0], 16) & 0x01) == 1
    end

    def locally_administered?
      (Integer(octets_array[0], 16) & 0x02) == 2
    end

    def to_s
      @octets
    end

    def ==(other)
      other.is_a?(MacAddress) && @octets == other.octets
    end

    alias_method :eql?, :==

    def hash
      @octets.hash
    end
  end
end
