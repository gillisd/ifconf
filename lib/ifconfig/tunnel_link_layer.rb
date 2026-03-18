# frozen_string_literal: true

module Ifconfig
  class TunnelLinkLayer < LinkLayer
    def initialize(hardware_addr: nil, tx_queue_len: nil)
      super(encapsulation: :tunnel, hardware_addr: nil, tx_queue_len: tx_queue_len)
    end
  end
end
