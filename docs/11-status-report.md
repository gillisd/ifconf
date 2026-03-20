# 11 — Status Report (2026-03-20)

## Project Health

| Metric | Value |
|--------|-------|
| Specs | 490 examples, 0 failures |
| Rubocop | 0 offenses |
| CI | Green (actions/checkout@v6) |
| Branch | master (clean) |
| Open PRs | 0 |
| Open issues | 1 |

## What Exists

### Core Domain Model

All frozen value objects with rdoc documentation:

- `MacAddress` — canonical lowercase octets, backed by MAC_ADDR regex
- `Ipv4Config` — Network::IP address + IPRange::CIDR for subnet math
- `NullIpv4Config` — null object, same interface as Ipv4Config
- `Ipv6Config` — Network::IP address + prefix + scope (with derive_scope)
- `InterfaceFlags` — flags bitmask + symbolic names + MTU
- `InterfaceStatistics` — RX/TX counters with aggregates and error_rate
- `ParseError` — non-fatal parse failure with severity
- `LinkLayer` — base class with factory, 5 subclasses:
  `EthernetLinkLayer`, `LoopbackLinkLayer`, `TunnelLinkLayer`,
  `PppLinkLayer`, `UnknownLinkLayer`
- `NetworkInterface` — entity, identity by name
- `Snapshot` — result object, enumerable over interfaces

### Anti-Corruption Layer (Line Value Objects)

Five frozen value objects forming the boundary between ifconfig text and
the domain model. Extract literal fields only — no classification.

- `HeaderLine` — name, flags_int, flag_names, mtu (from header line string)
- `Ipv4Line` — address, netmask, prefix, broadcast (from inet line string)
- `Ipv6Line` — address, prefix_length, scope_id (from inet6 line string)
- `LinkLayerLine` — encapsulation, mac, tx_queue_len (from RawBlock)
- `StatisticsGroup` — receive, transmit, collisions, present? (from RawBlock)

Two-phase pipeline:
1. Text to line value objects (raw strings, integers, symbols)
2. Line value objects to domain objects (Network::IP, MacAddress, etc.)

`Ifconf.parse` handles phase 2 — it is the only place domain objects are
constructed from line data.

### Infrastructure

- `RawTextSplitter` + `RawBlock` + `BlockAccumulator` — splits raw text
  into per-interface blocks
- `MaskConverter` — pure subnet math (dotted, hex, CIDR prefix conversion)
- Zeitwerk autoloading
- ronin-support for IP/MAC types

### Test Coverage

- 12 integration pipelines (Linux, macOS, error degradation, edge cases)
- Per-class unit specs for every domain object and line value object
- Shared test factories in `InterfaceFactories` module

## PRs Merged

| # | Title | Summary |
|---|-------|---------|
| 2 | Implement full ifconfig parser | Complete domain model, parsers, integration tests |
| 1 | Rename gem: ifconfig to ifconf | Gem/module/path rename (ifconfig taken on RubyGems) |
| 3 | Resolve all rubocop offenses | 314 to 0 offenses, rdoc on all classes, spec restructuring |
| 4 | Parser redesign: line value objects | Replaced 5 *Parser singletons with frozen value objects |

## Open Issue

`InterfaceStatistics#to_h` refactor — uses instance variables directly instead
of attr_reader methods. Tracked in issues.rec. Low priority, cosmetic.

## Out of Scope

- `ip addr show` support
- BSD ifconfig format
- Thread safety
- Gem not yet published to RubyGems

## Key Architecture Decisions

- **No IpAddress wrapper.** Network::IP used directly — it validates,
  classifies, compares, and formats.
- **No SubnetMask class.** MaskConverter + prefix integers + IPRange::CIDR.
- **Null object for IPv4.** NullIpv4Config responds to same interface as
  Ipv4Config. NetworkInterface#ipv4_config never returns nil.
- **ACL boundary.** Line objects extract literal strings from ifconfig text.
  The domain layer classifies. Validated by analysis of 5 reference repos
  (mail, nokogiri, facter, ohai, netaddr).
- **scope_id not scope** on Ipv6Line. Reports what the text says (:link,
  :global, :host, or nil). Ipv6Config.build derives meaning from the address.
- **receive/transmit not rx/tx.** Domain language should be readable without
  networking jargon.
- **Named regex constants.** All inline regexes extracted to constants.
  Line classes own the pattern that identifies their line type
  (Ipv4Line::INET_PATTERN, Ipv6Line::INET6_PATTERN).
