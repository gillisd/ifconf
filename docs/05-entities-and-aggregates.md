# 05 — Entity & Snapshot: Full Method Catalog

## 5.1 NetworkInterface (Entity)

```
┌─────────────────────────────────────────────────────────────────┐
│ NetworkInterface (Entity)                                       │
│                                                                 │
│ IDENTITY                                                        │
│   name : String                # "eth0", "lo", "wlan0"         │
│                                                                 │
│ ATTRIBUTES                                                      │
│   flags       : InterfaceFlags                                  │
│   link_layer  : LinkLayer                                       │
│   ipv4_config : Ipv4Config | nil                                │
│   ipv6_configs: Array<Ipv6Config>   # can have multiple v6     │
│   statistics  : InterfaceStatistics                             │
│                                                                 │
│ CLASS METHODS                                                   │
│   .build(name:, flags:, link_layer:, ipv4_config: nil,          │
│          ipv6_configs: [], statistics:) → NetworkInterface       │
│                                                                 │
│ QUERY METHODS                                                   │
│   #up? → Boolean                  # flags.up?                   │
│   #running? → Boolean             # flags.running?              │
│   #operational? → Boolean         # flags.operational?          │
│   #loopback? → Boolean            # flags or link_layer         │
│   #ethernet? → Boolean            # link_layer.ethernet?        │
│   #has_ipv4? → Boolean            # ipv4_config != nil          │
│   #has_ipv6? → Boolean            # ipv6_configs.any?           │
│   #has_ip? → Boolean              # has_ipv4? || has_ipv6?      │
│   #ipv4_address → IpAddress | nil                               │
│   #ipv6_addresses → Array<IpAddress>                            │
│   #all_addresses → Array<IpAddress>                             │
│   #mac_address → MacAddress | nil                               │
│   #mtu → Integer                                                │
│                                                                 │
│ STATISTICS METHODS                                              │
│   #healthy? → Boolean                                           │
│   #error_rate → Float                                           │
│   #total_traffic → Integer                                      │
│                                                                 │
│ NETWORK METHODS                                                 │
│   #owns_ip?(ip : IpAddress) → Boolean                           │
│   #subnet_size → Integer | nil                                  │
│                                                                 │
│ IDENTITY / EQUALITY                                             │
│   #==(other) → Boolean       # name-based                      │
│   #eql?(other) → Boolean                                        │
│   #hash → Integer            # name.hash                       │
│   #to_s → String             # name                            │
│   #inspect → String                                             │
│                                                                 │
│ INVARIANTS                                                      │
│   name matches /\A[a-zA-Z0-9.:_-]+\z/                          │
│   if loopback? → ipv4 address should be 127.x.x.x              │
│   if !loopback? && ethernet? → mac_address must be present      │
└─────────────────────────────────────────────────────────────────┘
```

## 5.2 Snapshot (Result Object)

```
┌─────────────────────────────────────────────────────────────────┐
│ Snapshot (Result Object)                                        │
│                                                                 │
│ Returned by Ifconfig.parse(). Holds the parsed            │
│ interfaces and any non-fatal errors encountered during parsing. │
│                                                                 │
│ ATTRIBUTES                                                      │
│   captured_at : Time                                            │
│   interfaces  : Hash<String, NetworkInterface>                  │
│   errors      : Array<ParseError>                               │
│                                                                 │
│ CLASS METHODS                                                   │
│   .build(interfaces : Array<NetworkInterface>,                   │
│          errors : Array<ParseError>) → Snapshot                  │
│                                                                 │
│ LOOKUP METHODS                                                  │
│   #find_by_name(name : String) → NetworkInterface | nil         │
│   #[](name : String) → NetworkInterface | nil                   │
│   #find_by_ip(ip : IpAddress) → NetworkInterface | nil          │
│   #find_by_mac(mac : MacAddress) → NetworkInterface | nil       │
│                                                                 │
│ FILTER METHODS                                                  │
│   #all → Array<NetworkInterface>                                │
│   #names → Array<String>                                        │
│   #count → Integer                                              │
│   #operational → Array<NetworkInterface>                         │
│   #with_ip → Array<NetworkInterface>                             │
│   #with_ipv4 → Array<NetworkInterface>                           │
│   #with_ipv6 → Array<NetworkInterface>                           │
│   #ethernet_interfaces → Array<NetworkInterface>                 │
│   #loopback → NetworkInterface | nil                             │
│   #up → Array<NetworkInterface>                                  │
│   #down → Array<NetworkInterface>                                │
│                                                                 │
│ AGGREGATE QUERIES                                               │
│   #all_ipv4_addresses → Array<IpAddress>                         │
│   #all_ipv6_addresses → Array<IpAddress>                         │
│   #all_mac_addresses → Array<MacAddress>                         │
│   #total_rx_bytes → Integer                                     │
│   #total_tx_bytes → Integer                                     │
│   #unhealthy_interfaces → Array<NetworkInterface>                │
│                                                                 │
│ ERROR QUERIES                                                   │
│   #errors? → Boolean            # errors.any?                   │
│   #error_count → Integer                                        │
│   #warnings → Array<ParseError>                                  │
│   #hard_errors → Array<ParseError>                               │
│                                                                 │
│ ENUMERABLE                                                      │
│   include Enumerable                                            │
│   #each(&block) → yields NetworkInterface                        │
│                                                                 │
│ INVARIANTS                                                      │
│   no duplicate interface names                                  │
│   captured_at is non-nil                                        │
└─────────────────────────────────────────────────────────────────┘
```
