# frozen_string_literal: true

require "ronin/support/network/ip"

module Ifconfig
  class IpAddress
    attr_reader :inner

    def initialize(inner)
      @inner = inner
      freeze
    end

    def self.parse(raw)
      raise InvalidIpAddress, raw if raw.nil? || raw.empty?

      cleaned = raw.to_s.sub(/%.*\z/, "")
      inner = Ronin::Support::Network::IP.new(cleaned)
      new(inner)
    rescue IPAddr::InvalidAddressError, Ronin::Support::Network::InvalidIP
      raise InvalidIpAddress, raw
    end

    def self.valid?(raw)
      parse(raw)
      true
    rescue InvalidIpAddress
      false
    end

    def self.extract(text, version: nil)
      Ronin::Support::Network::IP.extract(text, version: version).map { |ip| new(ip) }
    end

    def address
      @inner.address
    end

    def version
      @inner.ipv4? ? :v4 : :v6
    end

    def ipv4?
      version == :v4
    end

    def ipv6?
      version == :v6
    end

    def loopback?
      @inner.loopback?
    end

    def link_local?
      @inner.link_local?
    end

    def private?
      @inner.private?
    end

    def to_i
      @inner.to_i
    end

    def to_s
      address
    end

    def canonical
      @inner.to_string
    end

    def ==(other)
      other.is_a?(IpAddress) && @inner == other.inner
    end

    alias_method :eql?, :==

    def hash
      @inner.hash
    end
  end
end
