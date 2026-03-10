# frozen_string_literal: true

module Ifconfig
  class Error < StandardError; end

  class MalformedBlockError < Error
    attr_reader :raw_text, :line_number

    def initialize(message, raw_text: nil, line_number: nil)
      @raw_text = raw_text
      @line_number = line_number
      super(message)
    end
  end

  class InvalidMacAddress < Error
    attr_reader :raw_value

    def initialize(raw_value)
      @raw_value = raw_value
      super("invalid MAC address: #{raw_value}")
    end
  end

  class InvalidIpAddress < Error
    attr_reader :raw_value, :version_hint

    def initialize(raw_value, version_hint = nil)
      @raw_value = raw_value
      @version_hint = version_hint
      super("invalid IP address: #{raw_value}")
    end
  end

  class InvalidSubnetMask < Error
    attr_reader :raw_value

    def initialize(raw_value)
      @raw_value = raw_value
      super("invalid subnet mask: #{raw_value}")
    end
  end

  class InvalidInterfaceName < Error
    attr_reader :raw_value

    def initialize(raw_value)
      @raw_value = raw_value
      super("invalid interface name: #{raw_value}")
    end
  end
end
