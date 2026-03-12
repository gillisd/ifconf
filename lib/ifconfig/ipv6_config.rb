# frozen_string_literal: true

require "ronin/support/network/ip"
require "ronin/support/network/ip_range/cidr"

module Ifconfig
  class Ipv6Config
    attr_reader :address, :prefix_length, :scope

    def initialize(address, prefix_length, scope)
      @address = address
      @prefix_length = prefix_length
      @scope = scope
      freeze
    end

    def self.build(addr:, prefix:, scope: nil)
      address = Ronin::Support::Network::IP.new(addr)
      scope ||= derive_scope(address)
      new(address, prefix, scope)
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

    def global?     = @scope == :global
    def link_local? = @scope == :link

    def includes_ip?(ip)
      cidr = Ronin::Support::Network::IPRange::CIDR.new("#{@address}/#{@prefix_length}")
      cidr.include?(ip.to_s)
    end

    def to_cidr_string = "#{@address}/#{@prefix_length}"

    def ==(other)
      other.is_a?(Ipv6Config) &&
        @address == other.address &&
        @prefix_length == other.prefix_length &&
        @scope == other.scope
    end

    alias_method :eql?, :==

    def hash = [@address, @prefix_length, @scope].hash
  end
end
