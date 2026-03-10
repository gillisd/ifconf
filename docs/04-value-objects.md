# 04 — Value Objects: Full Method Catalog

## 4.1 MacAddress

```
┌─────────────────────────────────────────────────────────────────┐
│ MacAddress (Value Object)                                       │
│                                                                 │
│ BACKED BY: Ronin::Support::Text::Patterns::MAC_ADDR            │
│                                                                 │
│ ATTRIBUTES                                                      │
│   octets : String    # "aa:bb:cc:dd:ee:ff" (canonical: lower)  │
│                                                                 │
│ CLASS METHODS                                                   │
│   .parse(raw : String) → MacAddress                             │
│   .valid?(raw : String) → Boolean                               │
│   .extract_all(text : String) → Array<MacAddress>               │
│                                                                 │
│ INSTANCE METHODS                                                │
│   #octets_array → Array<String>                                 │
│   #vendor_prefix → String          # OUI "aa:bb:cc"            │
│   #broadcast? → Boolean            # ff:ff:ff:ff:ff:ff          │
│   #multicast? → Boolean            # LSB of first octet == 1   │
│   #locally_administered? → Boolean # 2nd bit of first octet    │
│   #to_s → String                                                │
│   #==(other) → Boolean                                          │
│   #eql?(other) → Boolean                                        │
│   #hash → Integer                                               │
│                                                                 │
│ INVARIANTS                                                      │
│   octets must match /^[0-9a-f]{2}(:[0-9a-f]{2}){5}$/i          │
└─────────────────────────────────────────────────────────────────┘
```

## 4.2 IpAddress

```
┌─────────────────────────────────────────────────────────────────┐
│ IpAddress (Value Object)                                        │
│                                                                 │
│ WRAPS: Ronin::Support::Network::IP (extends IPAddr)             │
│                                                                 │
│ ATTRIBUTES                                                      │
│   inner : Ronin::Support::Network::IP                           │
│                                                                 │
│ CLASS METHODS                                                   │
│   .parse(raw : String) → IpAddress                              │
│   .extract(text : String, version: nil) → Array<IpAddress>      │
│   .valid?(raw : String) → Boolean                               │
│                                                                 │
│ INSTANCE METHODS                                                │
│   #address → String                                             │
│   #version → Symbol          # :v4 or :v6                       │
│   #ipv4? → Boolean                                              │
│   #ipv6? → Boolean                                              │
│   #loopback? → Boolean                                          │
│   #link_local? → Boolean                                        │
│   #private? → Boolean                                           │
│   #to_i → Integer                                               │
│   #to_s → String                                                │
│   #canonical → String                                           │
│   #==(other) → Boolean                                          │
│   #eql?(other) → Boolean                                        │
│   #hash → Integer                                               │
│                                                                 │
│ INVARIANTS                                                      │
│   inner must be a valid Ronin::Support::Network::IP             │
└─────────────────────────────────────────────────────────────────┘
```

## 4.3 SubnetMask

```
┌─────────────────────────────────────────────────────────────────┐
│ SubnetMask (Value Object)                                       │
│                                                                 │
│ USES: MaskConverter (domain service) for mask↔prefix math       │
│                                                                 │
│ ATTRIBUTES                                                      │
│   mask_string   : String    # "255.255.255.0"                   │
│   prefix_length : Integer   # 24                                │
│   version       : Symbol    # :v4 or :v6                        │
│                                                                 │
│ CLASS METHODS                                                   │
│   .from_mask(mask : String) → SubnetMask                        │
│   .from_prefix(prefix : Integer, version : Symbol) → SubnetMask │
│   .valid_mask?(raw : String) → Boolean                          │
│                                                                 │
│ INSTANCE METHODS                                                │
│   #wildcard → String         # "0.0.0.255"                      │
│   #host_count → Integer      # 2^(bits - prefix_length)         │
│   #to_s → String                                                │
│   #to_cidr_suffix → String   # "/24"                            │
│   #==(other) → Boolean                                          │
│   #eql?(other) → Boolean                                        │
│   #hash → Integer                                               │
│                                                                 │
│ INVARIANTS                                                      │
│   prefix_length in 0..32 for :v4, 0..128 for :v6               │
│   mask must have contiguous high bits                           │
└─────────────────────────────────────────────────────────────────┘
```

## 4.4 Ipv4Config

```
┌─────────────────────────────────────────────────────────────────┐
│ Ipv4Config (Value Object)                                       │
│                                                                 │
│ USES: Ronin::Support::Network::IPRange::CIDR                    │
│                                                                 │
│ ATTRIBUTES                                                      │
│   address   : IpAddress                                         │
│   netmask   : SubnetMask                                        │
│   broadcast : IpAddress                                         │
│   cidr      : Ronin::Support::Network::IPRange::CIDR            │
│                                                                 │
│ CLASS METHODS                                                   │
│   .build(addr:, mask:, bcast: nil) → Ipv4Config                 │
│                                                                 │
│ INSTANCE METHODS                                                │
│   #network_address → IpAddress                                  │
│   #broadcast_address → IpAddress                                │
│   #host_range → Range                                           │
│   #includes_ip?(ip : IpAddress) → Boolean                       │
│   #host_count → Integer                                         │
│   #to_cidr_string → String                                      │
│   #==(other) → Boolean                                          │
│   #eql?(other) → Boolean                                        │
│   #hash → Integer                                               │
│                                                                 │
│ INVARIANTS                                                      │
│   address.version must be :v4                                   │
│   broadcast must fall within cidr range                         │
│   netmask.version must be :v4                                   │
└─────────────────────────────────────────────────────────────────┘
```

## 4.5 Ipv6Config

```
┌─────────────────────────────────────────────────────────────────┐
│ Ipv6Config (Value Object)                                       │
│                                                                 │
│ ATTRIBUTES                                                      │
│   address       : IpAddress                                     │
│   prefix_length : Integer                                       │
│   scope         : Symbol   # :global, :link, :host, :site      │
│   cidr          : Ronin::Support::Network::IPRange::CIDR        │
│                                                                 │
│ CLASS METHODS                                                   │
│   .build(addr:, prefix:, scope: nil) → Ipv6Config               │
│                                                                 │
│ INSTANCE METHODS                                                │
│   #global? → Boolean                                            │
│   #link_local? → Boolean                                        │
│   #includes_ip?(ip : IpAddress) → Boolean                       │
│   #to_cidr_string → String                                      │
│   #==(other) → Boolean                                          │
│   #eql?(other) → Boolean                                        │
│   #hash → Integer                                               │
│                                                                 │
│ INVARIANTS                                                      │
│   address.version must be :v6                                   │
│   prefix_length in 0..128                                       │
└─────────────────────────────────────────────────────────────────┘
```

## 4.6 InterfaceFlags

```
┌─────────────────────────────────────────────────────────────────┐
│ InterfaceFlags (Value Object)                                   │
│                                                                 │
│ ATTRIBUTES                                                      │
│   flags     : Set<Symbol>                                       │
│   raw_value : Integer                                           │
│   mtu       : Integer                                           │
│                                                                 │
│ CONSTANTS                                                       │
│   KNOWN_FLAGS = Set[:up, :broadcast, :debug, :loopback,        │
│     :pointopoint, :notrailers, :running, :noarp, :promisc,     │
│     :allmulti, :master, :slave, :multicast, :portsel,           │
│     :automedia, :dynamic, :lower_up, :dormant, :echo]          │
│                                                                 │
│ CLASS METHODS                                                   │
│   .parse(raw_value : Integer, flag_names : Array<String>,       │
│          mtu : Integer) → InterfaceFlags                        │
│                                                                 │
│ INSTANCE METHODS                                                │
│   #up? → Boolean                                                │
│   #broadcast? → Boolean                                         │
│   #running? → Boolean                                           │
│   #multicast? → Boolean                                         │
│   #loopback? → Boolean                                          │
│   #promisc? → Boolean                                           │
│   #noarp? → Boolean                                             │
│   #pointopoint? → Boolean                                       │
│   #lower_up? → Boolean                                          │
│   #has_flag?(flag : Symbol) → Boolean                           │
│   #operational? → Boolean     # up? && running?                 │
│   #flag_names → Array<Symbol>                                   │
│   #to_s → String                                                │
│   #==(other) → Boolean                                          │
│   #eql?(other) → Boolean                                        │
│   #hash → Integer                                               │
│                                                                 │
│ INVARIANTS                                                      │
│   mtu > 0                                                       │
│   flags ⊆ KNOWN_FLAGS (warn on unknown, don't reject)           │
└─────────────────────────────────────────────────────────────────┘
```

## 4.7 LinkLayer

```
┌─────────────────────────────────────────────────────────────────┐
│ LinkLayer (Value Object)                                        │
│                                                                 │
│ ATTRIBUTES                                                      │
│   encapsulation  : Symbol          # :ethernet, :loopback, etc. │
│   hardware_addr  : MacAddress | nil                             │
│   tx_queue_len   : Integer | nil                                │
│                                                                 │
│ CONSTANTS                                                       │
│   ENCAP_MAP = {                                                 │
│     'Ethernet'       => :ethernet,                              │
│     'Local Loopback' => :loopback,                              │
│     'IPIP Tunnel'    => :tunnel,                                │
│     'IPv6-in-IPv4'   => :tunnel,                                │
│     'Point-to-Point' => :ppp,                                   │
│     'UNSPEC'         => :none                                   │
│   }                                                             │
│                                                                 │
│ CLASS METHODS                                                   │
│   .parse(encap_string : String, hwaddr : String | nil,          │
│          txqueuelen : Integer | nil) → LinkLayer                 │
│                                                                 │
│ INSTANCE METHODS                                                │
│   #ethernet? → Boolean                                          │
│   #loopback? → Boolean                                          │
│   #tunnel? → Boolean                                            │
│   #ppp? → Boolean                                               │
│   #has_hardware_addr? → Boolean                                 │
│   #to_s → String                                                │
│   #==(other) → Boolean                                          │
│   #eql?(other) → Boolean                                        │
│   #hash → Integer                                               │
│                                                                 │
│ INVARIANTS                                                      │
│   if :loopback → hardware_addr must be nil                      │
│   if :ethernet → hardware_addr must be present                  │
└─────────────────────────────────────────────────────────────────┘
```

## 4.8 InterfaceStatistics

```
┌─────────────────────────────────────────────────────────────────┐
│ InterfaceStatistics (Value Object)                              │
│                                                                 │
│ ATTRIBUTES                                                      │
│   rx_packets, tx_packets   : Integer                            │
│   rx_bytes,   tx_bytes     : Integer                            │
│   rx_errors,  tx_errors    : Integer                            │
│   rx_dropped, tx_dropped   : Integer                            │
│   rx_overruns, tx_overruns : Integer                            │
│   rx_frame                 : Integer                            │
│   tx_carrier               : Integer                            │
│   collisions               : Integer                            │
│                                                                 │
│ CLASS METHODS                                                   │
│   .zero → InterfaceStatistics                                   │
│   .build(rx: {}, tx: {}, collisions: 0) → InterfaceStatistics   │
│                                                                 │
│ INSTANCE METHODS                                                │
│   #total_packets → Integer                                      │
│   #total_bytes → Integer                                        │
│   #total_errors → Integer                                       │
│   #total_dropped → Integer                                      │
│   #error_rate → Float                                           │
│   #drop_rate → Float                                            │
│   #healthy? → Boolean                                           │
│   #rx_bytes_human → String    # "1.2 GiB"                      │
│   #tx_bytes_human → String    # "456.7 MiB"                    │
│   #to_h → Hash                                                  │
│   #==(other) → Boolean                                          │
│   #eql?(other) → Boolean                                        │
│   #hash → Integer                                               │
│                                                                 │
│ INVARIANTS                                                      │
│   all integer attributes >= 0                                   │
└─────────────────────────────────────────────────────────────────┘
```

## 4.9 ParseError

```
┌─────────────────────────────────────────────────────────────────┐
│ ParseError (Value Object)                                       │
│                                                                 │
│ PURPOSE: Captures a non-fatal parse failure. Collected on       │
│          Snapshot#errors instead of being published to an        │
│          event bus. The caller inspects errors after parsing.    │
│                                                                 │
│ ATTRIBUTES                                                      │
│   raw_fragment : String     # the unparseable text              │
│   reason       : String     # human-readable explanation        │
│   line_number  : Integer    # 0-based line in original input    │
│   severity     : Symbol     # :warning or :error                │
│                                                                 │
│ CONSTANTS                                                       │
│   SEVERITIES = Set[:warning, :error]                            │
│                                                                 │
│ CLASS METHODS                                                   │
│   .build(raw:, reason:, line:, severity: :error) → ParseError   │
│                                                                 │
│ INSTANCE METHODS                                                │
│   #error? → Boolean                                             │
│   #warning? → Boolean                                           │
│   #message → String    # "line 42: reason (fragment preview)"   │
│   #to_s → String       # alias of #message                     │
│   #to_h → Hash                                                  │
│   #==(other) → Boolean                                          │
│   #eql?(other) → Boolean                                        │
│   #hash → Integer                                               │
│                                                                 │
│ INVARIANTS                                                      │
│   line_number >= 0                                              │
│   severity ∈ SEVERITIES                                         │
│   reason is non-empty                                           │
└─────────────────────────────────────────────────────────────────┘
```
