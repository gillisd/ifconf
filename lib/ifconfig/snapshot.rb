# frozen_string_literal: true

module Ifconfig
  class Snapshot
    include Enumerable

    attr_reader :captured_at, :interfaces, :errors

    def initialize(interfaces, errors, captured_at)
      @interfaces = interfaces.freeze
      @errors = errors.freeze
      @captured_at = captured_at
      freeze
    end

    def self.build(interfaces:, errors:)
      iface_hash = {}
      interfaces.each do |iface|
        raise Ifconfig::Error, "duplicate interface name: #{iface.name}" if iface_hash.key?(iface.name)

        iface_hash[iface.name] = iface
      end

      new(iface_hash, errors, Time.now)
    end

    def each(&block)
      @interfaces.each_value(&block)
    end

    def find_by_name(name)
      @interfaces[name]
    end

    alias_method :[], :find_by_name

    def find_by_ip(ip)
      ip_obj = ip.is_a?(IpAddress) ? ip : IpAddress.parse(ip.to_s)
      @interfaces.each_value do |iface|
        return iface if iface.owns_ip?(ip_obj)
      end
      nil
    end

    def find_by_mac(mac)
      mac_obj = mac.is_a?(MacAddress) ? mac : MacAddress.parse(mac.to_s)
      @interfaces.each_value do |iface|
        return iface if iface.mac_address == mac_obj
      end
      nil
    end

    def all
      @interfaces.values
    end

    def names
      @interfaces.keys
    end

    def count
      @interfaces.size
    end

    def operational
      all.select(&:operational?)
    end

    def with_ip
      all.select(&:has_ip?)
    end

    def with_ipv4
      all.select(&:has_ipv4?)
    end

    def with_ipv6
      all.select(&:has_ipv6?)
    end

    def ethernet_interfaces
      all.select(&:ethernet?)
    end

    def loopback
      all.find(&:loopback?)
    end

    def up
      all.select(&:up?)
    end

    def down
      all.reject(&:up?)
    end

    def all_ipv4_addresses
      all.flat_map { |i| i.has_ipv4? ? [i.ipv4_address] : [] }.uniq
    end

    def all_ipv6_addresses
      all.flat_map(&:ipv6_addresses).uniq
    end

    def all_mac_addresses
      all.filter_map(&:mac_address).uniq
    end

    def total_rx_bytes
      all.sum { |i| i.statistics.rx_bytes }
    end

    def total_tx_bytes
      all.sum { |i| i.statistics.tx_bytes }
    end

    def unhealthy_interfaces
      all.reject(&:healthy?)
    end

    def errors?
      @errors.any?
    end

    def error_count
      @errors.length
    end

    def warnings
      @errors.select(&:warning?)
    end

    def hard_errors
      @errors.select(&:error?)
    end
  end
end
