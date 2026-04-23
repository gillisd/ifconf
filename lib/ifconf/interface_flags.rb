module Ifconf
  # Represents the set of flags and MTU reported on an interface header line.
  class InterfaceFlags
    include PatternMatchable

    KNOWN_FLAGS = Set[
      :up, :broadcast, :debug, :loopback, :pointopoint, :notrailers,
      :running, :noarp, :promisc, :allmulti, :master, :slave, :multicast,
      :portsel, :automedia, :dynamic, :lower_up, :dormant, :echo,
      :smart, :simplex
    ].freeze

    attr_reader :flags, :raw_value, :mtu

    def self.parse(raw_value, flag_names, mtu)
      flags = Set.new
      flag_names.each do |name|
        sym = name.downcase.to_sym
        if KNOWN_FLAGS.include?(sym)
          flags << sym
        else
          warn "unknown flag: #{name}"
        end
      end
      new(flags, raw_value, mtu)
    end

    def initialize(flags, raw_value, mtu)
      raise Ifconf::Error, "mtu must be >= 0" unless mtu >= 0

      @flags = flags.freeze
      @raw_value = raw_value
      @mtu = mtu
      freeze
    end

    def up?
      @flags.include?(:up)
    end

    def broadcast?
      @flags.include?(:broadcast)
    end

    def running?
      @flags.include?(:running)
    end

    def multicast?
      @flags.include?(:multicast)
    end

    def loopback?
      @flags.include?(:loopback)
    end

    def promisc?
      @flags.include?(:promisc)
    end

    def noarp?
      @flags.include?(:noarp)
    end

    def pointopoint?
      @flags.include?(:pointopoint)
    end

    def lower_up?
      @flags.include?(:lower_up)
    end

    def flag?(flag)
      @flags.include?(flag)
    end

    def operational?
      up? && running?
    end

    def flag_names
      @flags.to_a
    end

    def to_s
      "<#{@flags.map { |f| f.to_s.upcase }.join(",")}>"
    end

    def to_h
      {
        flag_names: @flags,
        raw_value: @raw_value,
        mtu: @mtu,
        up: up?,
        running: running?,
        broadcast: broadcast?,
        multicast: multicast?,
        loopback: loopback?,
        promisc: promisc?,
        noarp: noarp?,
        pointopoint: pointopoint?,
        lower_up: lower_up?,
        operational: operational?,
      }
    end

    def ==(other)
      other.is_a?(InterfaceFlags) &&
        @flags == other.flags &&
        @raw_value == other.raw_value &&
        @mtu == other.mtu
    end

    alias eql? ==

    def hash
      [@flags, @raw_value, @mtu].hash
    end
  end
end
