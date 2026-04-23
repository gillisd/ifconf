module Ifconf
  # Base class for link-layer types, holding encapsulation kind, hardware address, and TX queue length.
  class LinkLayer
    include PatternMatchable

    attr_reader :encapsulation, :hardware_addr, :tx_queue_len

    def self.build(encap_string, hardware_addr, tx_queue_len)
      klass = case encap_string
              when "Ethernet" then EthernetLinkLayer
              when "Local Loopback" then LoopbackLinkLayer
              when "IPIP Tunnel", "IPv6-in-IPv4" then TunnelLinkLayer
              when "Point-to-Point Protocol", "Point-to-Point" then PppLinkLayer
              else UnknownLinkLayer
              end
      klass.new(hardware_addr: hardware_addr, tx_queue_len: tx_queue_len)
    end

    def initialize(encapsulation:, hardware_addr:, tx_queue_len:)
      @encapsulation = encapsulation
      @hardware_addr = hardware_addr
      @tx_queue_len = tx_queue_len
      freeze
    end

    def to_s = @encapsulation.to_s

    def to_h
      {
        encapsulation: @encapsulation,
        hardware_addr: @hardware_addr,
        tx_queue_len: @tx_queue_len,
      }
    end

    def ==(other)
      other.is_a?(LinkLayer) &&
        @encapsulation == other.encapsulation &&
        @hardware_addr == other.hardware_addr &&
        @tx_queue_len == other.tx_queue_len
    end

    alias eql? ==

    def hash = [@encapsulation, @hardware_addr, @tx_queue_len].hash
  end
end
