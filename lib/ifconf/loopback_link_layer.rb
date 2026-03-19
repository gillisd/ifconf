module Ifconf
  # Link layer for loopback interfaces, which have no hardware address.
  class LoopbackLinkLayer < LinkLayer
    def initialize(tx_queue_len:, hardware_addr: nil)
      raise Ifconf::Error, "loopback must not have hardware address" if hardware_addr

      super(encapsulation: :loopback, hardware_addr: nil, tx_queue_len: tx_queue_len)
    end
  end
end
