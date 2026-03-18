module Ifconf
  # Null object standing in for a missing IPv4 configuration on an interface.
  class NullIpv4Config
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
  end
end
