# 08 — Exception Hierarchy

```
Ifconfig::Error < StandardError
  │
  ├── Ifconfig::MalformedBlockError
  │     Unparseable interface block.
  │     Carries: raw_text, line_number
  │
  ├── Ifconfig::InvalidMacAddress
  │     MAC address validation failed.
  │     Carries: raw_value
  │
  ├── Ifconfig::InvalidSubnetMask
  │     Non-contiguous bits or out-of-range prefix.
  │     Carries: raw_value
  │
  └── Ifconfig::InvalidInterfaceName
        Name doesn't match /\A[a-zA-Z0-9.:_-]+\z/.
        Carries: raw_value
```

There is NO `InvalidIpAddress`. Ronin-support's `Network::InvalidIP` is
used directly. Parsers rescue it at the boundary and wrap in
`MalformedBlockError`.

All exceptions live in `lib/ifconfig/errors.rb` and are autoloaded by
Zeitwerk. `Ifconfig::Error` is already defined in `lib/ifconfig.rb`.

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
      end
    end

    Snapshot.build(interfaces: interfaces.values, errors: errors)
  end
end
```

### In Parsers (wrapping ronin exceptions)

```pseudo
# In Ipv4LineParser
def self.parse(block)
  ip = Network::IP.new(raw_addr)
rescue Network::InvalidIP => e
  raise MalformedBlockError.new(
    message:     e.message,
    raw_text:    block.raw,
    line_number: block.start_line
  )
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

### Design Notes

`MalformedBlockError` is the only exception caught during parsing. It is
rescued internally and converted to a `ParseError` value object on the
`Snapshot#errors` array. The caller never sees it.

`InvalidMacAddress`, `InvalidSubnetMask`, and `InvalidInterfaceName` are
raised during value object construction. If they occur inside a block
parse, they bubble up as the cause of a `MalformedBlockError`.

`Network::InvalidIP` from ronin-support is rescued in `Ipv4LineParser`
and `Ipv6LineParser` and re-raised as `MalformedBlockError`.
