# frozen_string_literal: true

module Ifconfig
  class SubnetMask
    attr_reader :mask_string, :prefix_length, :version

    def initialize(mask_string, prefix_length, version)
      @mask_string = mask_string
      @prefix_length = prefix_length
      @version = version
      freeze
    end

    def self.from_mask(mask)
      raise InvalidSubnetMask, mask unless Parsers::MaskConverter.valid_mask?(mask)

      prefix = Parsers::MaskConverter.dotted_to_prefix(mask)
      new(mask, prefix, :v4)
    end

    def self.from_prefix(prefix, version)
      max = version == :v4 ? 32 : 128
      raise InvalidSubnetMask, prefix.to_s if prefix < 0 || prefix > max

      if version == :v4
        mask = Parsers::MaskConverter.prefix_to_dotted(prefix)
        new(mask, prefix, version)
      else
        new(nil, prefix, version)
      end
    end

    def self.valid_mask?(raw)
      Parsers::MaskConverter.valid_mask?(raw)
    end

    def wildcard
      Parsers::MaskConverter.wildcard(@prefix_length)
    end

    def host_count
      bits = @version == :v4 ? 32 : 128
      2**(bits - @prefix_length)
    end

    def to_s
      @mask_string || "/#{@prefix_length}"
    end

    def to_cidr_suffix
      "/#{@prefix_length}"
    end

    def ==(other)
      other.is_a?(SubnetMask) &&
        @prefix_length == other.prefix_length &&
        @version == other.version
    end

    alias_method :eql?, :==

    def hash
      [@prefix_length, @version].hash
    end
  end
end
