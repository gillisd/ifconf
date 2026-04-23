module Ifconf
  # Null object standing in for a missing IPv4 configuration on an interface.
  class NullIpv4Config
    include PatternMatchable

    def initialize
      freeze
    end

    def address           = nil
    def broadcast         = nil
    def prefix_length     = nil
    def network_address   = nil
    def broadcast_address = nil
    def host_range        = nil
    def includes_ip?(_)   = false
    def host_count        = 0
    def to_cidr_string    = nil
    def present?          = false

    def to_h
      {
        address: nil,
        broadcast: nil,
        prefix_length: nil,
        network_address: nil,
        broadcast_address: nil,
        present: false,
      }
    end
  end
end
