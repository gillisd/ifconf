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
- `zeitwerk` for autoloading (already wired)
- Each file requires only the ronin-support modules it uses directly

## Zeitwerk

This project uses Zeitwerk for autoloading. Every class lives under `module Ifconfig`.

- `lib/ifconfig/mac_address.rb` defines `Ifconfig::MacAddress`
- `lib/ifconfig/parsers/mask_converter.rb` defines `Ifconfig::Parsers::MaskConverter`
- `lib/ifconfig/errors.rb` is an exception: it is ignored by Zeitwerk and
  required manually in `lib/ifconfig.rb`. It defines all exception classes
  directly under `Ifconfig::` (e.g. `Ifconfig::MalformedBlockError`).

When creating new files, the class name must match the file path per Zeitwerk
conventions. Run `bundle exec rake zeitwerk:validate` to verify.

## Resolved Design Decisions

- Corrupted MAC on ether line (e.g. `ZZ:ZZ:ZZ:ZZ:ZZ:ZZ`): LinkLayerParser raises
  MalformedBlockError with message `"invalid MAC address on ether line"`
- Missing scopeid on inet6 line: derive scope from address.
  `fe80::/10` → `:link`, `::1/128` → `:host`, everything else → `:global`.
  Same derivation for unrecognized scope strings.
- Hex netmasks (BSD `0xffffff00`): out of scope for v1. Dotted-decimal only.

## Implementation Order

Build and test each phase completely before moving to the next.

1. **Exceptions** — `lib/ifconfig/errors.rb`. Already stubbed with full hierarchy.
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
  ifconfig.rb                          # top-level module, .parse method, requires errors.rb
  ifconfig/
    errors.rb                          # exception hierarchy (Zeitwerk-ignored, manually required)
    mac_address.rb                     # Ifconfig::MacAddress
    ip_address.rb                      # Ifconfig::IpAddress
    subnet_mask.rb                     # Ifconfig::SubnetMask
    interface_flags.rb                 # Ifconfig::InterfaceFlags
    interface_statistics.rb            # Ifconfig::InterfaceStatistics
    parse_error.rb                     # Ifconfig::ParseError
    ipv4_config.rb                     # Ifconfig::Ipv4Config
    ipv6_config.rb                     # Ifconfig::Ipv6Config
    link_layer.rb                      # Ifconfig::LinkLayer
    network_interface.rb               # Ifconfig::NetworkInterface
    snapshot.rb                        # Ifconfig::Snapshot
    parsers/
      mask_converter.rb                # Ifconfig::Parsers::MaskConverter
      raw_text_splitter.rb             # Ifconfig::Parsers::RawTextSplitter
      header_line_parser.rb            # Ifconfig::Parsers::HeaderLineParser
      link_layer_parser.rb             # Ifconfig::Parsers::LinkLayerParser
      ipv4_line_parser.rb              # Ifconfig::Parsers::Ipv4LineParser
      ipv6_line_parser.rb              # Ifconfig::Parsers::Ipv6LineParser
      statistics_parser.rb             # Ifconfig::Parsers::StatisticsParser
spec/
  spec_helper.rb
  support/
    fixtures.rb                        # shared fixture strings from spec-skeleton.yml
  ifconfig/
    mac_address_spec.rb
    ip_address_spec.rb
    subnet_mask_spec.rb
    interface_flags_spec.rb
    interface_statistics_spec.rb
    parse_error_spec.rb
    ipv4_config_spec.rb
    ipv6_config_spec.rb
    link_layer_spec.rb
    network_interface_spec.rb
    snapshot_spec.rb
    parsers/
      mask_converter_spec.rb
      raw_text_splitter_spec.rb
      header_line_parser_spec.rb
      link_layer_parser_spec.rb
      ipv4_line_parser_spec.rb
      ipv6_line_parser_spec.rb
      statistics_parser_spec.rb
  integration/
    parse_pipeline_spec.rb
```

## Testing

- RSpec (already configured in .rspec, Gemfile, spec_helper.rb)
- One spec file per class under `spec/`
- Extract fixture strings from `spec-skeleton.yml` into `spec/support/fixtures.rb`
  as a shared module. Do not duplicate fixtures across files.
- All value objects must be frozen after construction — test this.
- Run: `bundle exec rake spec`
- Verify autoloading: `bundle exec rake zeitwerk:validate`

## ronin-support Require Strategy

```ruby
# In ip_address.rb
require 'ronin/support/network/ip'

# In ipv4_config.rb and ipv6_config.rb
require 'ronin/support/network/ip_range/cidr'

# In mac_address.rb, link_layer_parser.rb, ipv4_line_parser.rb, ipv6_line_parser.rb
require 'ronin/support/text/patterns'
```
