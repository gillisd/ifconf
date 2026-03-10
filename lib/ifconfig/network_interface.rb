# frozen_string_literal: true

module Ifconfig
  class NetworkInterface
    NAME_PATTERN = /\A[a-zA-Z0-9.:_-]+\z/

    attr_reader :name, :flags, :link_layer, :ipv4_config, :ipv6_configs, :statistics

    def initialize(name:, flags:, link_layer:, ipv4_config:, ipv6_configs:, statistics:)
      raise InvalidInterfaceName, name unless name.is_a?(String) && name.match?(NAME_PATTERN)

      @name = name
      @flags = flags
      @link_layer = link_layer
      @ipv4_config = ipv4_config
      @ipv6_configs = ipv6_configs.freeze
      @statistics = statistics
      freeze
    end

    def self.build(name:, flags:, link_layer:, ipv4_config: nil, ipv6_configs: [], statistics:)
      new(name: name, flags: flags, link_layer: link_layer,
          ipv4_config: ipv4_config, ipv6_configs: ipv6_configs, statistics: statistics)
    end

    def up?
      @flags.up?
    end

    def running?
      @flags.running?
    end

    def operational?
      @flags.operational?
    end

    def loopback?
      @flags.loopback? || @link_layer.loopback?
    end

    def ethernet?
      @link_layer.ethernet?
    end

    def has_ipv4?
      !@ipv4_config.nil?
    end

    def has_ipv6?
      @ipv6_configs.any?
    end

    def has_ip?
      has_ipv4? || has_ipv6?
    end

    def ipv4_address
      @ipv4_config&.address
    end

    def ipv6_addresses
      @ipv6_configs.map(&:address)
    end

    def all_addresses
      addrs = []
      addrs << @ipv4_config.address if has_ipv4?
      addrs.concat(ipv6_addresses)
      addrs
    end

    def mac_address
      @link_layer.hardware_addr
    end

    def mtu
      @flags.mtu
    end

    def healthy?
      @statistics.healthy?
    end

    def error_rate
      @statistics.error_rate
    end

    def total_traffic
      @statistics.total_bytes
    end

    def owns_ip?(ip)
      ip_obj = ip.is_a?(IpAddress) ? ip : IpAddress.parse(ip.to_s)

      if has_ipv4? && @ipv4_config.includes_ip?(ip_obj)
        return true
      end

      @ipv6_configs.any? { |c| c.includes_ip?(ip_obj) }
    end

    def subnet_size
      @ipv4_config&.netmask&.host_count
    end

    def to_s
      @name
    end

    def inspect
      "#<#{self.class} name=#{@name}>"
    end

    def ==(other)
      other.is_a?(NetworkInterface) && @name == other.name
    end

    alias_method :eql?, :==

    def hash
      @name.hash
    end
  end
end
