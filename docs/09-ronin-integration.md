# 09 — ronin-support Integration Points

## Integration Matrix

| Our Class             | ronin-support Class/Constant              | How Used                    |
|-----------------------|-------------------------------------------|-----------------------------|
| IpAddress             | `Network::IP`                             | Wraps as `inner` attribute  |
| IpAddress.extract     | `Network::IP.extract`                     | Delegates directly          |
| IpAddress validation  | `Network::InvalidIP`                      | Rescues & re-raises         |
| Ipv4Config.cidr       | `IPRange::CIDR`                           | Built from `addr/prefix`    |
| Ipv4Config.includes?  | `CIDR#include?`                           | Delegates                   |
| Ipv6Config.cidr       | `IPRange::CIDR`                           | Built from `addr/prefix`    |
| MacAddress.parse      | `Text::Patterns::MAC_ADDR`                | Regex extraction            |
| Ipv4LineParser        | `Text::Patterns::IPV4_ADDR`               | Line scanning               |
| Ipv6LineParser        | `Text::Patterns::IPV6_ADDR`               | Line scanning               |
| LinkLayerParser       | `Text::Patterns::MAC_ADDR`                | MAC extraction              |
| MaskConverter         | `IPRange::CIDR` (indirectly)              | Prefix ↔ mask math          |
| (verification oracle) | `IP.local_addresses`                      | Cross-check parsed IPs      |

## ronin-support Classes Used Directly

### Ronin::Support::Network::IP

- Extends Ruby's `IPAddr`
- Adds: `#ipv4?`, `#ipv6?`, `#ipv4_mapped?`, `.extract(text, version)`
- Adds: `.local_addresses`, `.local_ips`, `.public_ip`
- Handles `%iface` suffix stripping
- Our `IpAddress` wraps this as `inner`

### Ronin::Support::Network::IPRange::CIDR

- CIDR notation parsing and math
- `#include?(ip)` — membership test
- `#first` / `#last` — network and broadcast addresses
- `#size` — number of addresses
- `#each` — enumerate all IPs in range
- `.range(first, last)` — compute CIDR from two endpoints
- Our `Ipv4Config` and `Ipv6Config` hold this as `cidr`

### Ronin::Support::Text::Patterns

- `MAC_ADDR` — `/[0-9a-fA-F]{2}(?::[0-9a-fA-F]{2}){5}/`
- `IPV4_ADDR` — decimal octet with optional `/prefix`
- `IPV6_ADDR` — full v6 regex with optional `/prefix`
- `IP_ADDR` — combined `IPV4_ADDR | IPV6_ADDR`

### Ronin::Support::Network::InvalidIP

- Exception class extending `IPAddr::InvalidAddressError`
- Our `InvalidIpAddress` wraps this

## Architecture Position

```
┌─────────────────────────────────────────────┐
│  Ifconfig (Public API)                │
│  .parse(raw_text) → Snapshot                │
├─────────────────────────────────────────────┤
│  Domain Model                               │
│  (NetworkInterface, Snapshot,               │
│   InterfaceFlags, InterfaceStatistics, …)   │
├─────────────────────────────────────────────┤
│  ronin-support Network Layer  ◄── HERE      │
│  (IP, IPRange::CIDR, Text::Patterns,        │
│   InvalidIP, IP.extract, MAC_ADDR regex)    │
├─────────────────────────────────────────────┤
│  Ruby stdlib (IPAddr, Socket)               │
└─────────────────────────────────────────────┘
```

ronin-support sits as **infrastructure** beneath our domain model.
Our value objects wrap ronin-support types to maintain domain purity.
The parser never exposes ronin-support directly in its public API —
only through our own types (IpAddress, Ipv4Config, etc.).
