module Ifconf
  # Link layer for interfaces whose encapsulation type is not recognized.
  class UnknownLinkLayer < LinkLayer
    def initialize(tx_queue_len: nil, **)
      super(encapsulation: :unknown, hardware_addr: nil, tx_queue_len: tx_queue_len)
    end
  end
end
