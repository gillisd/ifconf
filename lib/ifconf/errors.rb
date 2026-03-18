module Ifconf
  class Error < StandardError; end

  # Raised when a raw ifconfig text block cannot be parsed into a valid interface.
  class MalformedBlockError < Error
    attr_reader :raw_text, :line_number

    def initialize(message, raw_text: nil, line_number: nil)
      @raw_text = raw_text
      @line_number = line_number
      super(message)
    end
  end

  # Raised when a string does not conform to the expected MAC address format.
  class InvalidMacAddress < Error
    attr_reader :raw_value

    def initialize(raw_value)
      @raw_value = raw_value
      super("invalid MAC address: #{raw_value}")
    end
  end

  # Raised when a subnet mask value is not valid.
  class InvalidSubnetMask < Error
    attr_reader :raw_value

    def initialize(raw_value)
      @raw_value = raw_value
      super("invalid subnet mask: #{raw_value}")
    end
  end

  # Raised when an interface name contains invalid characters.
  class InvalidInterfaceName < Error
    attr_reader :raw_value

    def initialize(raw_value)
      @raw_value = raw_value
      super("invalid interface name: #{raw_value}")
    end
  end
end
