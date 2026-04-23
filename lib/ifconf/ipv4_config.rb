require "ronin/support/network/ip"
require "ronin/support/network/ip_range/cidr"

module Ifconf
  # Holds an interface's IPv4 address, prefix length, broadcast, and subnet math via CIDR.
  class Ipv4Config
    include PatternMatchable

    attr_reader :address, :broadcast

    def self.build(addr:, prefix:, bcast: nil)
      address = Network::IP.new(addr)
      broadcast = bcast ? Network::IP.new(bcast) : nil
      cidr = Network::IPRange::CIDR.new("#{address}/#{prefix}")
      new(address, broadcast, cidr)
    end

    def initialize(address, broadcast, cidr)
      @address = address
      @broadcast = broadcast
      @cidr = cidr
      freeze
    end

    def prefix_length     = @cidr.prefix
    def network_address   = Network::IP.new(@cidr.first.to_s)
    def broadcast_address = Network::IP.new(@cidr.last.to_s)
    def host_range        = network_address..broadcast_address
    def includes_ip?(ip)  = @cidr.include?(ip.to_s)
    def host_count        = @cidr.size - 2
    def to_cidr_string    = "#{@address}/#{prefix_length}"
    def present?          = true

    def to_h
      {
        address: @address,
        broadcast: @broadcast,
        prefix_length: prefix_length,
        network_address: network_address,
        broadcast_address: broadcast_address,
        present: true,
      }
    end

    def ==(other)
      other.is_a?(Ipv4Config) &&
        @address == other.address &&
        prefix_length == other.prefix_length &&
        @broadcast == other.broadcast
    end

    alias eql? ==

    def hash = [@address, prefix_length, @broadcast].hash
  end
end
