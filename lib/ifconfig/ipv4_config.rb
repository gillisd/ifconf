# frozen_string_literal: true

require "ronin/support/network/ip_range/cidr"

module Ifconfig
  class Ipv4Config
    attr_reader :address, :netmask, :broadcast, :cidr

    def initialize(address, netmask, broadcast, cidr)
      @address = address
      @netmask = netmask
      @broadcast = broadcast
      @cidr = cidr
      freeze
    end

    def self.build(addr:, mask:, bcast: nil)
      address = IpAddress.parse(addr)
      netmask = SubnetMask.from_mask(mask)
      raise Ifconfig::Error, "address must be v4" unless address.version == :v4
      raise Ifconfig::Error, "netmask must be v4" unless netmask.version == :v4

      broadcast = bcast ? IpAddress.parse(bcast) : nil
      cidr = Ronin::Support::Network::IPRange::CIDR.new("#{address.address}/#{netmask.prefix_length}")

      new(address, netmask, broadcast, cidr)
    end

    def network_address
      IpAddress.parse(@cidr.first.to_s)
    end

    def broadcast_address
      IpAddress.parse(@cidr.last.to_s)
    end

    def host_range
      network_address..broadcast_address
    end

    def includes_ip?(ip)
      ip = IpAddress.parse(ip.to_s) unless ip.is_a?(IpAddress)
      @cidr.include?(ip.address)
    end

    def host_count
      @netmask.host_count
    end

    def to_cidr_string
      "#{@address.address}/#{@netmask.prefix_length}"
    end

    def ==(other)
      other.is_a?(Ipv4Config) &&
        @address == other.address &&
        @netmask == other.netmask &&
        @broadcast == other.broadcast
    end

    alias_method :eql?, :==

    def hash
      [@address, @netmask, @broadcast].hash
    end
  end
end
