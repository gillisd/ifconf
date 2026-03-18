module Ifconf
  # Link layer for Point-to-Point Protocol interfaces.
  class PppLinkLayer < LinkLayer
    def initialize(tx_queue_len: nil, **)
      super(encapsulation: :ppp, hardware_addr: nil, tx_queue_len: tx_queue_len)
    end
  end
end
