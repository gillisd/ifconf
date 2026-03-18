# Revised Masterplan

Two concerns folded into one pass: remove type-checking antipatterns,
and stop wrapping ronin-support classes that already do the job.

---

## Deletions

### Delete IpAddress, Ipv4Address, Ipv6Address

`Ronin::Support::Network::IP < IPAddr` already provides:
`#ipv4?`, `#ipv6?`, `#loopback?`, `#private?`, `#link_local?`,
`#include?`, `#prefix`, `#to_i`, `#to_s`, `#==`, `#eql?`, `#hash`,
`#address`, `#broadcast?`, `#canonical`, `.extract`, validation
via `InvalidIP`, `%iface` suffix stripping.

Our IpAddress added nothing. Use `Network::IP` directly everywhere.

**Files deleted:**
- `lib/ifconfig/ip_address.rb`
- `lib/ifconfig/ipv4_address.rb` (never created)
- `lib/ifconfig/ipv6_address.rb` (never created)
- `spec/ifconfig/ip_address_spec.rb`
- `docs/04-value-objects.md` §4.2

### Delete SubnetMask

The parser reads `"netmask 255.255.255.0"`, `MaskConverter` turns it
into prefix length `24`, and we build `IPRange::CIDR.new("addr/24")`.
SubnetMask was just carrying a number between those two steps.

Callers who want the dotted mask back call
`MaskConverter.prefix_to_dotted(config.prefix_length)`.

**Files deleted:**
- `lib/ifconfig/subnet_mask.rb`
- `spec/ifconfig/subnet_mask_spec.rb`
- `docs/04-value-objects.md` §4.3

### Delete InvalidIpAddress

Parsers rescue `Ronin::Support::Network::InvalidIP` directly and
wrap in `MalformedBlockError` at the parse boundary.

**Files deleted:**
- Remove from `lib/ifconfig/errors.rb`
- Remove from `spec/ifconfig/errors_spec.rb`

### Keep InvalidSubnetMask

Raised by `MaskConverter` when given non-contiguous bits or
out-of-range prefix. Still needed — ronin has no mask conversion.

---

## Changes to existing classes

### Ipv4Config — redesign internals

**Was:** holds `IpAddress` + `SubnetMask` + optional broadcast `IpAddress`.

**Now:** holds `Network::IP` (address) + `IPRange::CIDR` (network) +
optional `Network::IP` (broadcast).

```ruby
class Ipv4Config
  attr_reader :address          # Network::IP
  attr_reader :broadcast        # Network::IP | nil

  def prefix_length      = @cidr.prefix
  def network_address    = Network::IP.new(@cidr.first)
  def broadcast_address  = Network::IP.new(@cidr.last)
  def includes_ip?(ip)   = @cidr.include?(ip)
  def host_count         = @cidr.size - 2
  def to_cidr_string     = @cidr.to_s
  def present?           = true
end
```

No `#netmask` accessor. If callers want dotted mask:
`MaskConverter.prefix_to_dotted(config.prefix_length)`.

**Builder:** `Ipv4Config.build(addr:, prefix:, bcast:)` where
`prefix` is an integer (MaskConverter already converted it upstream).

### NullIpv4Config — new

Same public interface as `Ipv4Config`:
```ruby
class NullIpv4Config
  def address           = nil
  def broadcast         = nil
  def prefix_length     = nil
  def network_address   = nil
  def broadcast_address = nil
  def includes_ip?(_)   = false
  def host_count        = 0
  def to_cidr_string    = nil
  def present?          = false
end
```

### Ipv6Config — simplify

**Was:** holds `IpAddress` + prefix + scope + internal `IPRange::CIDR`.

**Now:** holds `Network::IP` + prefix integer + scope symbol.

```ruby
class Ipv6Config
  attr_reader :address          # Network::IP
  attr_reader :prefix_length    # Integer
  attr_reader :scope            # Symbol (:link, :host, :global)

  def includes_ip?(ip) = IPRange::CIDR.new("#{address}/#{prefix_length}").include?(ip)
  def to_cidr_string   = "#{address}/#{prefix_length}"
  def global?          = scope == :global
  def link_local?      = scope == :link
end
```

### LinkLayer → subclass hierarchy (unchanged from refactoring plan)

```
Ifconfig::LinkLayer (base)
  ├── Ifconfig::EthernetLinkLayer    # hardware_addr → MacAddress (required)
  ├── Ifconfig::LoopbackLinkLayer    # hardware_addr → nil
  ├── Ifconfig::TunnelLinkLayer      # hardware_addr → nil
  ├── Ifconfig::PppLinkLayer         # hardware_addr → nil
  └── Ifconfig::UnknownLinkLayer     # hardware_addr → nil
```

Every subclass responds to `#hardware_addr` and `#encapsulation`.
Callers never ask what type — they call `#hardware_addr` and use
the result (or nil). If they need to filter by encapsulation, they
compare `#encapsulation` (a data value the object provides).

Factory: `LinkLayer.build(encap_string, hwaddr, txqueuelen)` returns
the correct subclass.

**Delete from base and all subclasses:**
`#ethernet?`, `#loopback?`, `#tunnel?`, `#ppp?`, `#has_hardware_addr?`

### NetworkInterface — cleanup

**Delete:**
- `#has_ipv4?` — null object handles it
- `#has_ipv6?` — `ipv6_configs.any?` is a collection query
- `#has_ip?` — gone
- `#ethernet?` — gone

**Simplify:**
- `#loopback?` → delegates to `flags.loopback?` only (not link_layer)
- `#mac_address` → `link_layer.hardware_addr` (polymorphic, no branching)
- `#ipv4_address` → `ipv4_config.address` (null object returns nil)
- `#ipv4_config` → always returns object, never nil

**Keep unchanged:**
- `#up?`, `#running?`, `#operational?` → flag delegation
- `#ipv6_addresses`, `#all_addresses`, `#mtu`, `#healthy?`,
  `#error_rate`, `#total_traffic`, `#owns_ip?`, `#subnet_size`

### Snapshot — filter updates

- `#with_ipv4` → `select { |i| i.ipv4_config.present? }`
- `#with_ipv6` → `select { |i| i.ipv6_configs.any? }`
- `#with_ip` → combines both
- `#ethernet_interfaces` → `select { |i| i.link_layer.encapsulation == :ethernet }`
- `#all_ipv4_addresses` → returns `Array<Network::IP>` (not our deleted class)
- `#all_ipv6_addresses` → returns `Array<Network::IP>`
- `#find_by_ip(ip)` → accepts `Network::IP` or `String`

### Parsers — type changes

- `Ipv4LineParser.parse` → returns `Ipv4Config` (built with `Network::IP` + prefix integer)
- `Ipv6LineParser.parse` → returns `Array<Ipv6Config>` (built with `Network::IP`)
- `LinkLayerParser.parse` → returns correct `LinkLayer` subclass via factory
- Both line parsers rescue `Ronin::Support::Network::InvalidIP` and
  wrap in `MalformedBlockError`

### MaskConverter — unchanged

Still converts dotted-decimal ↔ prefix, validates contiguity.
The only difference: callers pass prefix integers to `Ipv4Config.build`
instead of constructing a `SubnetMask`.

---

## What stays exactly as planned

- `MacAddress` — ronin only has a regex, our class does real work
- `InvalidMacAddress` — raised by MacAddress.new
- `InvalidSubnetMask` — raised by MaskConverter
- `InvalidInterfaceName` — raised during header parsing
- `MalformedBlockError` — caught and collected as ParseError
- `InterfaceFlags` — flag predicates query set membership, not types
- `InterfaceStatistics` — nothing in ronin for this
- `ParseError` — `#error?`/`#warning?` query a data attribute
- `RawTextSplitter`, `HeaderLineParser`, `StatisticsParser` — unchanged

---

## Revised class catalog

```
Ifconfig (Module)
  .parse(raw_text) → Snapshot


Ifconfig::MacAddress
  .parse(raw) → MacAddress
  .valid?(raw) → Boolean
  .extract_all(text) → Array<MacAddress>
  #octets → String
  #octets_array → Array<String>
  #vendor_prefix → String
  #broadcast? → Boolean
  #multicast? → Boolean
  #locally_administered? → Boolean
  #to_s → String
  #== #eql? #hash


Ifconfig::Ipv4Config
  .build(addr:, prefix:, bcast:) → Ipv4Config
  #address → Network::IP
  #broadcast → Network::IP | nil
  #prefix_length → Integer
  #network_address → Network::IP
  #broadcast_address → Network::IP
  #host_range → Range
  #includes_ip?(ip) → Boolean
  #host_count → Integer
  #to_cidr_string → String
  #present? → true
  #== #eql? #hash

Ifconfig::NullIpv4Config
  #address → nil
  #broadcast → nil
  #prefix_length → nil
  #network_address → nil
  #broadcast_address → nil
  #host_range → nil
  #includes_ip?(ip) → false
  #host_count → 0
  #to_cidr_string → nil
  #present? → false


Ifconfig::Ipv6Config
  .build(addr:, prefix:, scope:) → Ipv6Config
  #address → Network::IP
  #prefix_length → Integer
  #scope → Symbol
  #global? → Boolean
  #link_local? → Boolean
  #includes_ip?(ip) → Boolean
  #to_cidr_string → String
  #== #eql? #hash


Ifconfig::InterfaceFlags
  .parse(raw_value, flag_names, mtu) → InterfaceFlags
  #flags → Set<Symbol>
  #raw_value → Integer
  #mtu → Integer
  #up? → Boolean
  #broadcast? → Boolean
  #running? → Boolean
  #multicast? → Boolean
  #loopback? → Boolean
  #promisc? → Boolean
  #noarp? → Boolean
  #pointopoint? → Boolean
  #lower_up? → Boolean
  #has_flag?(flag) → Boolean
  #operational? → Boolean
  #flag_names → Array<Symbol>
  #to_s → String
  #== #eql? #hash


Ifconfig::LinkLayer (Base)
  .build(encap_string, hwaddr, txqueuelen) → subclass
  #encapsulation → Symbol
  #hardware_addr → MacAddress | nil
  #tx_queue_len → Integer | nil
  #to_s → String
  #== #eql? #hash

Ifconfig::EthernetLinkLayer < LinkLayer
  #encapsulation → :ethernet
  #hardware_addr → MacAddress          # always present

Ifconfig::LoopbackLinkLayer < LinkLayer
  #encapsulation → :loopback
  #hardware_addr → nil

Ifconfig::TunnelLinkLayer < LinkLayer
  #encapsulation → :tunnel
  #hardware_addr → nil

Ifconfig::PppLinkLayer < LinkLayer
  #encapsulation → :ppp
  #hardware_addr → nil

Ifconfig::UnknownLinkLayer < LinkLayer
  #encapsulation → :unknown
  #hardware_addr → nil


Ifconfig::InterfaceStatistics
  .zero → InterfaceStatistics
  .build(rx:, tx:, collisions:) → InterfaceStatistics
  #rx_packets → Integer
  #tx_packets → Integer
  #rx_bytes → Integer
  #tx_bytes → Integer
  #rx_errors → Integer
  #tx_errors → Integer
  #rx_dropped → Integer
  #tx_dropped → Integer
  #rx_overruns → Integer
  #tx_overruns → Integer
  #rx_frame → Integer
  #tx_carrier → Integer
  #collisions → Integer
  #total_packets → Integer
  #total_bytes → Integer
  #total_errors → Integer
  #total_dropped → Integer
  #error_rate → Float
  #drop_rate → Float
  #healthy? → Boolean
  #rx_bytes_human → String
  #tx_bytes_human → String
  #to_h → Hash
  #== #eql? #hash


Ifconfig::ParseError
  .build(raw:, reason:, line:, severity:) → ParseError
  #raw_fragment → String
  #reason → String
  #line_number → Integer
  #severity → Symbol
  #error? → Boolean
  #warning? → Boolean
  #message → String
  #to_s → String
  #to_h → Hash
  #== #eql? #hash


Ifconfig::NetworkInterface
  .build(name:, flags:, link_layer:, ipv4_config:, ipv6_configs:, statistics:)
  #name → String
  #flags → InterfaceFlags
  #link_layer → LinkLayer
  #ipv4_config → Ipv4Config | NullIpv4Config
  #ipv6_configs → Array<Ipv6Config>
  #statistics → InterfaceStatistics
  #up? → Boolean
  #running? → Boolean
  #operational? → Boolean
  #loopback? → Boolean                # delegates to flags only
  #ipv4_address → Network::IP | nil   # ipv4_config.address
  #ipv6_addresses → Array<Network::IP>
  #all_addresses → Array<Network::IP>
  #mac_address → MacAddress | nil     # link_layer.hardware_addr
  #mtu → Integer
  #healthy? → Boolean
  #error_rate → Float
  #total_traffic → Integer
  #owns_ip?(ip) → Boolean
  #subnet_size → Integer | nil
  #== #eql? #hash                     # name-based
  #to_s → String
  #inspect → String


Ifconfig::Snapshot
  .build(interfaces:, errors:) → Snapshot
  #captured_at → Time
  #interfaces → Hash
  #errors → Array<ParseError>
  #find_by_name(name) → NetworkInterface | nil
  #[](name) → NetworkInterface | nil
  #find_by_ip(ip) → NetworkInterface | nil
  #find_by_mac(mac) → NetworkInterface | nil
  #all → Array<NetworkInterface>
  #names → Array<String>
  #count → Integer
  #operational → Array<NetworkInterface>
  #with_ip → Array<NetworkInterface>
  #with_ipv4 → Array<NetworkInterface>
  #with_ipv6 → Array<NetworkInterface>
  #ethernet_interfaces → Array<NetworkInterface>
  #loopback → NetworkInterface | nil
  #up → Array<NetworkInterface>
  #down → Array<NetworkInterface>
  #all_ipv4_addresses → Array<Network::IP>
  #all_ipv6_addresses → Array<Network::IP>
  #all_mac_addresses → Array<MacAddress>
  #total_rx_bytes → Integer
  #total_tx_bytes → Integer
  #unhealthy_interfaces → Array<NetworkInterface>
  #errors? → Boolean
  #error_count → Integer
  #warnings → Array<ParseError>
  #hard_errors → Array<ParseError>
  #each → yields NetworkInterface     # Enumerable


Ifconfig::Parsers::RawTextSplitter
  .split(raw) → Array<RawBlock>
  .detect_format(raw) → Symbol

Ifconfig::Parsers::RawBlock
  #start_line → Integer
  #lines → Array<String>
  #raw → String
  #header_line → String
  #body_lines → Array<String>
  #find_line(pattern) → String | nil
  #find_lines(pattern) → Array<String>
  #empty? → Boolean

Ifconfig::Parsers::HeaderLineParser
  .parse(line) → HeaderResult

Ifconfig::Parsers::LinkLayerParser
  .parse(block) → LinkLayer subclass

Ifconfig::Parsers::Ipv4LineParser
  .parse(block) → Ipv4Config | nil

Ifconfig::Parsers::Ipv6LineParser
  .parse(block) → Array<Ipv6Config>

Ifconfig::Parsers::StatisticsParser
  .parse(block) → InterfaceStatistics

Ifconfig::Parsers::MaskConverter
  .dotted_to_prefix(mask) → Integer
  .prefix_to_dotted(prefix) → String
  .hex_to_prefix(hex) → Integer
  .hex_to_dotted(hex) → String
  .prefix_to_hex(prefix) → String
  .wildcard(prefix) → String
  .valid_mask?(mask) → Boolean


Ifconfig::Error < StandardError
Ifconfig::MalformedBlockError < Error
Ifconfig::InvalidMacAddress < Error
Ifconfig::InvalidSubnetMask < Error
Ifconfig::InvalidInterfaceName < Error
```


## Revised file layout

```
lib/
  ifconfig.rb
  ifconfig/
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
      header_line_parser.rb
      link_layer_parser.rb
      ipv4_line_parser.rb
      ipv6_line_parser.rb
      statistics_parser.rb
      mask_converter.rb

spec/
  spec_helper.rb
  support/
    fixtures.rb
  ifconfig/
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
      header_line_parser_spec.rb
      link_layer_parser_spec.rb
      ipv4_line_parser_spec.rb
      ipv6_line_parser_spec.rb
      statistics_parser_spec.rb
      mask_converter_spec.rb
  integration/
    parse_pipeline_spec.rb
```


## ronin-support require map

```ruby
# In ipv4_config.rb
require 'ronin/support/network/ip'
require 'ronin/support/network/ip_range/cidr'

# In ipv6_config.rb
require 'ronin/support/network/ip'

# In ipv4_line_parser.rb, ipv6_line_parser.rb
require 'ronin/support/network/ip'
require 'ronin/support/network/exceptions'   # InvalidIP

# In mac_address.rb, link_layer_parser.rb
require 'ronin/support/text/patterns'        # MAC_ADDR regex
```


## Build order

1. Exceptions (`errors.rb` — remove InvalidIpAddress)
2. MacAddress (leaf value object, uses ronin regex)
3. MaskConverter (pure functions)
4. Ipv4Config + NullIpv4Config (uses Network::IP, IPRange::CIDR)
5. Ipv6Config (uses Network::IP)
6. InterfaceFlags (standalone)
7. InterfaceStatistics (standalone)
8. ParseError (standalone)
9. LinkLayer base + 5 subclasses
10. NetworkInterface (depends on all above)
11. Snapshot (depends on NetworkInterface)
12. Parsers (produce all of the above from text)
13. Top-level `Ifconfig.parse` (orchestrator)
14. Integration tests


## What this plan supersedes

This replaces both:
- The original refactoring plan (`refactoring-plan.md`)
- The ronin audit recommendations (`ronin-audit.md`)
- The CLAUDE.md build order and file layout
- The spec-skeleton.yml class catalog

All three documents should be regenerated from this plan.
