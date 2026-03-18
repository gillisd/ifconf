# frozen_string_literal: true

module Ifconf
  class EthernetLinkLayer < LinkLayer
    def initialize(hardware_addr:, tx_queue_len:)
      raise Ifconf::Error, "ethernet requires hardware address" unless hardware_addr

      super(encapsulation: :ethernet, hardware_addr: hardware_addr, tx_queue_len: tx_queue_len)
    end
  end
end
