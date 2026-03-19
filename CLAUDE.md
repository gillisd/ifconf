# Ifconf

Gem `ifconf`, module `Ifconf`. Public API: `Ifconf.parse(raw_text) → Snapshot`.
Parses Linux `ifconfig -a` output into a rich domain model.

Rules:
1. DO NOT edit .rubocop.yml or add inline rubocop exemptions without explicit permission
2. DO NOT run any git command that will rewrite history without explicit permission
3. PREFER method & class extraction over comments
4. Making new files, classes, modules, and methods IS NOT overengineering
5. BEFORE writing code, identify which domain concept owns the behavior. Each class and module should have a single responsibility. If the new behavior doesn't fit an existing class's responsibility, create a new one — don't expand the scope of what's already there.
6. DO NOT name classes with suffixes like "-er" or "-or" unless using a canonical pattern name (e.g. Router, Controller)
7. ALWAYS write specs first. The workflow is: identify the domain concept (rule 5), write specs describing its behavior, then implement. No implementation without a failing spec.

## Key Files

Read these before implementing anything:

- `spec-skeleton.yml` — behavioral contract with concrete fixtures and expected values
- `revised-masterplan.md` — architecture decisions and rationale
- `docs/08-exceptions.md` — exception hierarchy
- `docs/09-ronin-integration.md` — how ronin-support types are used directly

## Dependencies

- Ruby `>= 3.4` in gemspec `required_ruby_version`
- `ronin-support`, `~> 1.1` as runtime dependency in gemspec
- `zeitwerk` for autoloading (already configured)
- Each file requires only the ronin-support modules it uses directly

## ronin-support: What We Use Directly

We do NOT wrap ronin-support types. We use them as-is in our public API.

- `Ronin::Support::Network::IP` — used everywhere as the IP address type.
  Provides `#ipv4?`, `#ipv6?`, `#loopback?`, `#private?`, `#link_local?`,
  `#include?`, `#prefix`, `#address`, `#to_s`, `#==`, validation, `.extract`.
  We have no `IpAddress` class. `Network::IP` IS our IP address.

- `Ronin::Support::Network::IPRange::CIDR` — used inside `Ipv4Config` for
  subnet math: `#include?`, `#first`, `#last`, `#size`.

- `Ronin::Support::Network::InvalidIP` — rescued by parsers at boundary,
  wrapped in `MalformedBlockError`. We have no `InvalidIpAddress` exception.

- `Ronin::Support::Text::Patterns::MAC_ADDR` — regex for MAC validation
  in `MacAddress` and `LinkLayerParser`.

## ronin-support Require Paths

```ruby
# In ipv4_config.rb
require 'ronin/support/network/ip'
require 'ronin/support/network/ip_range/cidr'

# In ipv6_config.rb
require 'ronin/support/network/ip'

# In ipv4_line_parser.rb, ipv6_line_parser.rb
require 'ronin/support/network/ip'
require 'ronin/support/network/exceptions'

# In mac_address.rb, link_layer_parser.rb
require 'ronin/support/text/patterns'
```

## Zeitwerk

File paths determine class names:

- `lib/ifconf/mac_address.rb` → `Ifconf::MacAddress`
- `lib/ifconf/parsers/mask_converter.rb` → `Ifconf::Parsers::MaskConverter`
- `lib/ifconf/parsers/header_line.rb` → `Ifconf::Parsers::HeaderLine`
- `lib/ifconf/parsers/statistics_group.rb` → `Ifconf::Parsers::StatisticsGroup`

All classes live under `module Ifconf`. Parsers live under `Ifconf::Parsers`.

## Exceptions

All exceptions namespaced under `Ifconf`:

- `Ifconf::Error < StandardError` (defined in `lib/ifconf.rb`)
- `Ifconf::MalformedBlockError < Ifconf::Error`
- `Ifconf::InvalidMacAddress < Ifconf::Error`
- `Ifconf::InvalidSubnetMask < Ifconf::Error`
- `Ifconf::InvalidInterfaceName < Ifconf::Error`

There is NO `InvalidIpAddress`. Parsers rescue `Network::InvalidIP` directly.

## Design Decisions

- **No IpAddress wrapper.** `Network::IP` used directly. It validates,
  classifies, compares, and formats. Wrapping it would add zero behavior.

- **No SubnetMask class.** `MaskConverter` converts dotted→prefix,
  `Ipv4Config` holds the prefix integer, `IPRange::CIDR` does subnet math.

- **No type-checking predicates.** No `has_ipv4?`, `has_ipv6?`, `has_ip?`,
  `ethernet?`, `is_a?` checks. Polymorphism and null objects instead.

- **LinkLayer subclasses.** `EthernetLinkLayer`, `LoopbackLinkLayer`,
  `TunnelLinkLayer`, `PppLinkLayer`, `UnknownLinkLayer`. Every subclass
  responds to `#hardware_addr` (MacAddress or nil) and `#encapsulation`
  (symbol). Callers never ask what type — they use the data.

- **Null object for IPv4.** `NullIpv4Config` responds to same interface as
  `Ipv4Config`. `NetworkInterface#ipv4_config` never returns nil.
  `#present?` → false on null, true on real.

  **NOTE:** `#present?` can collide with ActiveSupport. If this becomes a
  problem, rename to `#configured?` or `#assigned?`.

- **IPv6 uses empty array.** No null object needed — `[]` is already
  polymorphic for collections.

- Corrupted MAC on ether line → raises MalformedBlockError
- Missing scopeid on inet6 → derive scope from address
- Hex netmasks → out of scope for v1

## Build Order

1. **Exceptions** — `lib/ifconf/errors.rb`
2. **MacAddress** — uses ronin `MAC_ADDR` regex
3. **MaskConverter** — pure functions, prefix↔dotted conversion
4. **Ipv4Config + NullIpv4Config** — uses `Network::IP`, `IPRange::CIDR`
5. **Ipv6Config** — uses `Network::IP`
6. **InterfaceFlags** — standalone
7. **InterfaceStatistics** — standalone
8. **ParseError** — standalone
9. **LinkLayer base + 5 subclasses** — factory on base, each in own file
10. **NetworkInterface** — depends on all above
11. **Snapshot** — depends on NetworkInterface
12. **Line value objects** — extract fields from ifconfig text (Anti-Corruption Layer)
13. **Top-level `Ifconf.parse`** — orchestrator (builds domain objects from line fields)
14. **Integration tests**

## File Layout

```
lib/
  ifconf.rb
  ifconf/
    version.rb
    errors.rb
    mac_address.rb
    ipv4_config.rb
    null_ipv4_config.rb
    ipv6_config.rb
    interface_flags.rb
    interface_statistics.rb
    parse_error.rb
    link_layer.rb
    ethernet_link_layer.rb
    loopback_link_layer.rb
    tunnel_link_layer.rb
    ppp_link_layer.rb
    unknown_link_layer.rb
    network_interface.rb
    snapshot.rb
    parsers/
      raw_text_splitter.rb
      header_line.rb
      ipv4_line.rb
      ipv6_line.rb
      link_layer_line.rb
      statistics_group.rb
      mask_converter.rb

spec/
  spec_helper.rb
  support/
    fixtures.rb
  ifconf/
    mac_address_spec.rb
    ipv4_config_spec.rb
    null_ipv4_config_spec.rb
    ipv6_config_spec.rb
    interface_flags_spec.rb
    interface_statistics_spec.rb
    parse_error_spec.rb
    link_layer_spec.rb
    ethernet_link_layer_spec.rb
    loopback_link_layer_spec.rb
    tunnel_link_layer_spec.rb
    ppp_link_layer_spec.rb
    unknown_link_layer_spec.rb
    network_interface_spec.rb
    snapshot_spec.rb
    parsers/
      raw_text_splitter_spec.rb
      header_line_spec.rb
      ipv4_line_spec.rb
      ipv6_line_spec.rb
      link_layer_line_spec.rb
      statistics_group_spec.rb
      mask_converter_spec.rb
  integration/
    parse_pipeline_spec.rb
```

## Testing

- RSpec (configured in `.rspec` and `spec/spec_helper.rb`)
- One spec file per class
- Fixtures in `spec/support/fixtures.rb` as a shared module
- All value objects must be frozen after construction — test this
- Run: `bundle exec rake spec`

