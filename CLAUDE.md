# Ifconfig Parser

Gem `ifconfig`, module `Ifconfig`. Public API: `Ifconfig.parse(raw_text) → Snapshot`.
Parses Linux `ifconfig -a` output into a rich domain model.

## Key Files

Read these before implementing anything:

- `spec-skeleton.yml` — behavioral contract with concrete fixtures and expected values
- `docs/04-value-objects.md` — full method catalog for all 9 value objects
- `docs/05-entities-and-aggregates.md` — NetworkInterface entity + Snapshot
- `docs/06-domain-services.md` — all parser services with method signatures
- `docs/08-exceptions.md` — exception hierarchy
- `docs/09-ronin-integration.md` — how ronin-support types are wrapped

## Dependencies

- Ruby `>= 3.4` in gemspec `required_ruby_version`
- `ronin-support`, `~> 1.1` as runtime dependency in gemspec
- Each file requires only the ronin-support modules it uses directly

## Resolved Design Decisions

- Corrupted MAC on ether line (e.g. `ZZ:ZZ:ZZ:ZZ:ZZ:ZZ`): LinkLayerParser raises
  MalformedBlockError with message `"invalid MAC address on ether line"`
- Missing scopeid on inet6 line: derive scope from address.
  `fe80::/10` → `:link`, `::1/128` → `:host`, everything else → `:global`.
  Same derivation for unrecognized scope strings.
- Hex netmasks (BSD `0xffffff00`): out of scope for v1. Dotted-decimal only.

## Implementation Order

Build and test each phase completely before moving to the next.

1. **Exceptions** — `lib/ifconfig/errors.rb`. All others depend on these.
2. **Value objects (leaf)** — MacAddress, IpAddress, SubnetMask, InterfaceFlags,
   InterfaceStatistics, ParseError. No internal dependencies beyond exceptions.
3. **Value objects (composite)** — Ipv4Config, Ipv6Config, LinkLayer.
   Depend on Phase 2 value objects.
4. **Entity** — NetworkInterface. Depends on all value objects.
5. **MaskConverter** — `lib/ifconfig/parsers/mask_converter.rb`. Pure functions.
6. **Parser services** — RawTextSplitter, HeaderLineParser, LinkLayerParser,
   Ipv4LineParser, Ipv6LineParser, StatisticsParser. Each produces one value
   object type. Read `docs/06-domain-services.md` for signatures.
7. **Snapshot** — Result object. Depends on NetworkInterface + ParseError.
8. **Top-level module** — `lib/ifconfig.rb`. Orchestrates split → parse → collect.
9. **Integration tests** — Pipeline structure from spec-skeleton.yml.

## File Layout

```
lib/
  ifconfig.rb
  ifconfig/
    errors.rb
    mac_address.rb
    ip_address.rb
    subnet_mask.rb
    interface_flags.rb
    interface_statistics.rb
    parse_error.rb
    ipv4_config.rb
    ipv6_config.rb
    link_layer.rb
    network_interface.rb
    snapshot.rb
    parsers/
      mask_converter.rb
      raw_text_splitter.rb
      header_line_parser.rb
      link_layer_parser.rb
      ipv4_line_parser.rb
      ipv6_line_parser.rb
      statistics_parser.rb
test/
  test_helper.rb
  support/
    fixtures.rb
  ifconfig/
    test_mac_address.rb
    test_ip_address.rb
    test_subnet_mask.rb
    test_interface_flags.rb
    test_interface_statistics.rb
    test_parse_error.rb
    test_ipv4_config.rb
    test_ipv6_config.rb
    test_link_layer.rb
    test_network_interface.rb
    test_snapshot.rb
    parsers/
      test_mask_converter.rb
      test_raw_text_splitter.rb
      test_header_line_parser.rb
      test_link_layer_parser.rb
      test_ipv4_line_parser.rb
      test_ipv6_line_parser.rb
      test_statistics_parser.rb
  integration/
    test_parse_pipeline.rb
```

## Testing

- Minitest with `parallelize_me!` in every test class
- One test file per class under `test/`
- Extract fixture strings from `spec-skeleton.yml` into `test/support/fixtures.rb`
  as a shared module. Do not duplicate fixtures across files.
- All value objects must be frozen after construction — test this.

## ronin-support Require Strategy

```ruby
# In ip_address.rb
require 'ronin/support/network/ip'

# In ipv4_config.rb and ipv6_config.rb
require 'ronin/support/network/ip_range/cidr'

# In mac_address.rb, link_layer_parser.rb, ipv4_line_parser.rb, ipv6_line_parser.rb
require 'ronin/support/text/patterns'
```
