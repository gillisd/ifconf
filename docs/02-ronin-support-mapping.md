# 02 — ronin-support Network Namespace Mapping

## Relevant Files in ronin-support 1.1.1

### Core IP Classes
- `Ronin::Support::Network::IP` — wraps `IPAddr`, handles v4/v6, strips `%iface` suffix
- `Ronin::Support::Network::IPRange::CIDR` — CIDR math, enumeration, inclusion tests
- `Ronin::Support::Network::IPRange::Glob` — glob-style ranges (e.g. `10.0.1-3.*`)
- `Ronin::Support::Network::IPRange` — polymorphic wrapper over CIDR and Glob

### Text Patterns (Regex Constants)
- `Text::Patterns::MAC_ADDR` — `/[0-9a-fA-F]{2}(?::[0-9a-fA-F]{2}){5}/`
- `Text::Patterns::IPV4_ADDR` — decimal octet IPv4 with optional CIDR suffix
- `Text::Patterns::IPV6_ADDR` — full IPv6 regex with optional prefix length
- `Text::Patterns::IP_ADDR` — combined v4|v6

### Exceptions
- `Ronin::Support::Network::InvalidIP` — extends `IPAddr::InvalidAddressError`

### Mixins
- `Ronin::Support::Network::IP::Mixin` — `public_address`, `local_addresses`, etc.

## Key Capabilities for ifconfig Parsing

1. **`IP.extract(text, version)`** — scans raw text for all IPv4/IPv6 addresses
2. **`IP.local_addresses`** — OS-level address list via `Socket.ip_address_list` (verification oracle)
3. **`IPRange::CIDR.range(first, last)`** — computes CIDR from two endpoints
4. **`CIDR#include?(ip)`** — tests IP membership in range
5. **`IP#ipv4?` / `IP#ipv6?`** — version discrimination
6. **`IP#ipv4_mapped?`** — detects `::ffff:` mapped addresses
7. **`CIDR#first` / `CIDR#last`** — network and broadcast addresses
8. **`CIDR#size`** — number of addresses in range
9. **`CIDR#prefix`** — prefix length integer

## What ronin-support Does NOT Provide

| Concept | Gap |
|---|---|
| MacAddress class | Only a regex; no value object with equality/validation |
| InterfaceFlags | No flag parsing at all |
| InterfaceStatistics | No RX/TX counter model |
| NetworkInterface entity | No interface concept — ronin-support is IP-centric |
| Snapshot result object | No parsed-output container; fully custom |
| Netmask → prefix conversion | CIDR works from `addr/prefix` strings only |
| Text block splitting | Splitting on non-indented lines is custom |
