# frozen_string_literal: true

require "ronin/support/network/ip_range/cidr"

module Ifconfig
  class Ipv6Config
    attr_reader :address, :prefix_length, :scope, :cidr

    def initialize(address, prefix_length, scope, cidr)
      @address = address
      @prefix_length = prefix_length
      @scope = scope
      @cidr = cidr
      freeze
    end

    def self.build(addr:, prefix:, scope: nil)
      address = IpAddress.parse(addr)
      raise Ifconfig::Error, "address must be v6" unless address.version == :v6

      scope = derive_scope(address) if scope.nil?
      cidr = Ronin::Support::Network::IPRange::CIDR.new("#{address.address}/#{prefix}")

      new(address, prefix, scope, cidr)
    end

    def self.derive_scope(address)
      if address.link_local?
        :link
      elsif address.loopback?
        :host
      else
        :global
      end
    end

    def global?
      @scope == :global
    end

    def link_local?
      @scope == :link
    end

    def includes_ip?(ip)
      ip = IpAddress.parse(ip.to_s) unless ip.is_a?(IpAddress)
      @cidr.include?(ip.address)
    end

    def to_cidr_string
      "#{@address.address}/#{@prefix_length}"
    end

    def ==(other)
      other.is_a?(Ipv6Config) &&
        @address == other.address &&
        @prefix_length == other.prefix_length &&
        @scope == other.scope
    end

    alias_method :eql?, :==

    def hash
      [@address, @prefix_length, @scope].hash
    end
  end
end
