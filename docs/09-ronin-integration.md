# 09 — ronin-support Integration

## Principle

We use ronin-support types directly. We do NOT wrap them.

When ronin-support already provides a class or behavior, we use it as-is
in our public API. Our callers depend on `Network::IP` directly — this is
intentional. The `~> 1.1` constraint in the gemspec pins the major version.

## What We Use

### `Ronin::Support::Network::IP`

**Used as:** The IP address type everywhere. `Ipv4Config#address`,
`Ipv6Config#address`, `NetworkInterface#ipv4_address`,
`Snapshot#all_ipv4_addresses` all return `Network::IP`.

**Why no wrapper:** `Network::IP` inherits from stdlib `IPAddr` and adds
DNS, ASN, and PTR lookups. It validates on construction, strips `%iface`
suffixes, provides `#ipv4?`, `#ipv6?`, `#loopback?`, `#private?`,
`#link_local?`, `#include?`, `#prefix`, `#address`, `#to_s`, `#==`,
`#eql?`, `#hash`. A wrapper would delegate every method and add nothing.

**Require path:** `require 'ronin/support/network/ip'`

### `Ronin::Support::Network::IPRange::CIDR`

**Used as:** Internal subnet math engine inside `Ipv4Config`.

**Not exposed in public API.** Callers use `Ipv4Config#includes_ip?`,
`#host_count`, `#network_address`, `#broadcast_address` — they never
see the CIDR object.

**What it provides:**
- `#include?(ip)` — check if IP falls within the range
- `#first` — network address as string
- `#last` — broadcast address as string
- `#size` — total address count
- `#prefix` — prefix length integer

**Require path:** `require 'ronin/support/network/ip_range/cidr'`

### `Ronin::Support::Network::InvalidIP`

**Used as:** The exception for bad IP addresses. Rescued by parsers.

**Why no wrapper:** We have no `InvalidIpAddress` exception. Parsers
rescue `Network::InvalidIP` at the boundary and wrap it in
`MalformedBlockError` (our own exception). Callers never see
`InvalidIP` directly.

**Require path:** `require 'ronin/support/network/exceptions'`

### `Ronin::Support::Text::Patterns::MAC_ADDR`

**Used as:** Regex for initial MAC address validation in `MacAddress`
and for line matching in `LinkLayerParser`.

**Value:** `/[0-9a-fA-F]{2}(?::[0-9a-fA-F]{2}){5}/`

**Why we still need MacAddress class:** The regex only validates format.
Our `MacAddress` class provides `#broadcast?`, `#multicast?`,
`#locally_administered?`, `#vendor_prefix`, `#octets_array`, canonical
lowercase normalization, and proper `#==`/`#hash`. Ronin has no MAC
address class.

**Require path:** `require 'ronin/support/text/patterns'`

## What We Do NOT Use

- `Network::IP.extract` — we parse structured ifconfig output with
  our own line parsers, not free-text extraction
- `Network::IP#asn`, `#get_name`, `#host`, etc. — DNS/ASN lookups are
  out of scope for a parser gem
- `Network::IP.public_ip`, `.local_ips` — we parse text, not system state
- `IPRange::Glob` — we only deal with CIDR notation
- Everything else in ronin-support (crypto, binary, encoding, etc.)

## Require Map

```ruby
# ipv4_config.rb
require 'ronin/support/network/ip'
require 'ronin/support/network/ip_range/cidr'

# ipv6_config.rb
require 'ronin/support/network/ip'

# ipv4_line_parser.rb
require 'ronin/support/network/ip'
require 'ronin/support/network/exceptions'

# ipv6_line_parser.rb
require 'ronin/support/network/ip'
require 'ronin/support/network/exceptions'

# mac_address.rb
require 'ronin/support/text/patterns'

# link_layer_parser.rb
require 'ronin/support/text/patterns'
```

## Coupling Acknowledgment

Our public API returns `Network::IP` objects. This means our callers
have a transitive dependency on ronin-support. This is the right trade:

1. `Network::IP` is stable (inherits from stdlib `IPAddr`)
2. The `~> 1.1` gemspec constraint prevents breaking changes
3. Wrapping it would add files, tests, and maintenance for zero benefit
4. Our callers get DNS, ASN, and PTR lookups for free on any IP we return
