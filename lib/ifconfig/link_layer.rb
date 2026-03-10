# frozen_string_literal: true

module Ifconfig
  class LinkLayer
    ENCAP_MAP = {
      "Ethernet" => :ethernet,
      "Local Loopback" => :loopback,
      "IPIP Tunnel" => :tunnel,
      "IPv6-in-IPv4" => :tunnel,
      "Point-to-Point" => :ppp,
      "UNSPEC" => :none
    }.freeze

    attr_reader :encapsulation, :hardware_addr, :tx_queue_len

    def initialize(encapsulation, hardware_addr, tx_queue_len)
      if encapsulation == :loopback && hardware_addr
        raise Ifconfig::Error, "loopback must not have hardware address"
      end
      if encapsulation == :ethernet && hardware_addr.nil?
        raise Ifconfig::Error, "ethernet must have hardware address"
      end

      @encapsulation = encapsulation
      @hardware_addr = hardware_addr
      @tx_queue_len = tx_queue_len
      freeze
    end

    def self.parse(encap_string, hwaddr, txqueuelen)
      encapsulation = ENCAP_MAP.fetch(encap_string, :unknown)
      hardware_addr = hwaddr ? MacAddress.parse(hwaddr) : nil
      new(encapsulation, hardware_addr, txqueuelen)
    end

    def ethernet?
      @encapsulation == :ethernet
    end

    def loopback?
      @encapsulation == :loopback
    end

    def tunnel?
      @encapsulation == :tunnel
    end

    def ppp?
      @encapsulation == :ppp
    end

    def has_hardware_addr?
      !@hardware_addr.nil?
    end

    def to_s
      @encapsulation.to_s
    end

    def ==(other)
      other.is_a?(LinkLayer) &&
        @encapsulation == other.encapsulation &&
        @hardware_addr == other.hardware_addr &&
        @tx_queue_len == other.tx_queue_len
    end

    alias_method :eql?, :==

    def hash
      [@encapsulation, @hardware_addr, @tx_queue_len].hash
    end
  end
end
