# 08 — Exception Hierarchy

```
IfconfigError < StandardError
  │
  ├── MalformedBlockError
  │     Unparseable interface block.
  │     Carries: raw_text, line_number
  │
  ├── InvalidMacAddress
  │     MAC address validation failed.
  │     Carries: raw_value
  │
  ├── InvalidIpAddress
  │     Wraps Ronin::Support::Network::InvalidIP.
  │     Carries: raw_value, version_hint
  │
  ├── InvalidSubnetMask
  │     Non-contiguous bits or out-of-range prefix.
  │     Carries: raw_value
  │
  └── InvalidInterfaceName
        Name doesn't match /\A[a-zA-Z0-9.:_-]+\z/.
        Carries: raw_value
```

## Usage Patterns

### In the Parser (non-fatal → collected as ParseError)

```pseudo
module Ifconfig
  def self.parse(raw)
    errors = []

    blocks.each do |block|
      begin
        iface = parse_block(block)
        interfaces[iface.name] = iface
      rescue MalformedBlockError => e
        errors << ParseError.build(
          raw:      block.raw,
          reason:   e.message,
          line:     block.start_line,
          severity: :error
        )
        # continue parsing remaining blocks
      end
    end

    Snapshot.build(interfaces: interfaces.values, errors: errors)
  end
end
```

### In Value Object Construction (fatal)

```pseudo
class MacAddress
  def initialize(octets)
    raise InvalidMacAddress, octets unless self.class.valid?(octets)
    @octets = octets.downcase
    freeze
  end
end
```

```pseudo
class IpAddress
  def initialize(raw)
    @inner = Ronin::Support::Network::IP.new(raw)
  rescue Ronin::Support::Network::InvalidIP => e
    raise InvalidIpAddress.new(raw, e.message)
  end
end
```

### Design Notes

`MalformedBlockError` is the only exception caught during parsing. It is
rescued internally and converted to a `ParseError` value object on the
`Snapshot#errors` array. The caller never sees it.

`InvalidMacAddress`, `InvalidIpAddress`, `InvalidSubnetMask`, and
`InvalidInterfaceName` are raised during value object construction. If they
occur inside a block parse, they bubble up as the cause of a
`MalformedBlockError` (which is then caught and collected).
