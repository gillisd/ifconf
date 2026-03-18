# frozen_string_literal: true

module Ifconf
  class LoopbackLinkLayer < LinkLayer
    def initialize(hardware_addr: nil, tx_queue_len:)
      raise Ifconf::Error, "loopback must not have hardware address" if hardware_addr

      super(encapsulation: :loopback, hardware_addr: nil, tx_queue_len: tx_queue_len)
    end
  end
end
