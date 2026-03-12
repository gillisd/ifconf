# frozen_string_literal: true

require "ronin/support/network/ip"
require "ronin/support/network/ip_range/cidr"

module Ifconfig
  class Ipv4Config
    attr_reader :address, :broadcast

    def initialize(address, broadcast, cidr)
      @address = address
      @broadcast = broadcast
      @cidr = cidr
      freeze
    end

    def self.build(addr:, prefix:, bcast: nil)
      address = Ronin::Support::Network::IP.new(addr)
      broadcast = bcast ? Ronin::Support::Network::IP.new(bcast) : nil
      cidr = Ronin::Support::Network::IPRange::CIDR.new("#{address}/#{prefix}")
      new(address, broadcast, cidr)
    end

    def prefix_length     = @cidr.prefix
    def network_address   = Ronin::Support::Network::IP.new(@cidr.first.to_s)
    def broadcast_address = Ronin::Support::Network::IP.new(@cidr.last.to_s)
    def host_range        = network_address..broadcast_address
    def includes_ip?(ip)  = @cidr.include?(ip.to_s)
    def host_count        = @cidr.size - 2
    def to_cidr_string    = "#{@address}/#{prefix_length}"
    def present?          = true

    def ==(other)
      other.is_a?(Ipv4Config) &&
        @address == other.address &&
        prefix_length == other.prefix_length &&
        @broadcast == other.broadcast
    end

    alias_method :eql?, :==

    def hash = [@address, prefix_length, @broadcast].hash
  end
end
