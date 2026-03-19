module Ifconf
  # Link layer for IPIP and IPv6-in-IPv4 tunnel interfaces.
  class TunnelLinkLayer < LinkLayer
    def initialize(tx_queue_len: nil, **)
      super(encapsulation: :tunnel, hardware_addr: nil, tx_queue_len: tx_queue_len)
    end
  end
end
