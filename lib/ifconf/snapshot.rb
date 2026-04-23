module Ifconf
  # Immutable collection of parsed NetworkInterface objects and any parse errors from a single ifconfig run.
  class Snapshot
    include Enumerable

    attr_reader :captured_at, :interfaces, :errors

    def self.build(interfaces:, errors:)
      iface_hash = {}
      interfaces.each do |iface|
        raise Ifconf::Error, "duplicate interface name: #{iface.name}" if iface_hash.key?(iface.name)

        iface_hash[iface.name] = iface
      end

      new(iface_hash, errors, Time.now)
    end

    def initialize(interfaces, errors, captured_at)
      @interfaces = interfaces.freeze
      @errors = errors.freeze
      @captured_at = captured_at
      freeze
    end

    def each(&block)
      @interfaces.each_value(&block)
    end

    def find_by_name(name)
      @interfaces[name.to_s]
    end

    alias [] find_by_name

    def deconstruct_keys(keys)
      if keys
        keys.each_with_object({}) do |key, hash|
          name = key.to_s
          hash[key] = @interfaces[name] if @interfaces.key?(name)
        end
      else
        @interfaces.transform_keys(&:to_sym)
      end
    end

    def find_by_ip(ip)
      ip_str = ip.to_s
      find { |iface| iface.owns_ip?(ip_str) }
    end

    def find_by_mac(mac)
      mac_obj = MacAddress.parse(mac.to_s)
      find { |iface| iface.mac_address == mac_obj }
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
      all.select { |i| i.ipv4_config.present? || i.ipv6_configs.any? }
    end

    def with_ipv4
      all.select { |i| i.ipv4_config.present? }
    end

    def with_ipv6
      all.select { |i| i.ipv6_configs.any? }
    end

    def ethernet_interfaces
      all.select { |i| i.encapsulation == :ethernet }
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
      all.filter_map { |i| i.ipv4_config.address }.uniq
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

    def diff(other)
      SnapshotDiff.new(
        added: added_in(other),
        removed: removed_from(other),
        changed: changed_between(other),
      )
    end

    private

    def added_in(other)
      (other.interfaces.keys - @interfaces.keys).sort.map { |n| other.interfaces[n] }
    end

    def removed_from(other)
      (@interfaces.keys - other.interfaces.keys).sort.map { |n| @interfaces[n] }
    end

    def changed_between(other)
      (@interfaces.keys & other.interfaces.keys).sort.filter_map { |n| change_pair(n, other) }
    end

    def change_pair(name, other)
      before = @interfaces[name]
      after = other.interfaces[name]
      [before, after] unless before.same_state?(after)
    end
  end
end
