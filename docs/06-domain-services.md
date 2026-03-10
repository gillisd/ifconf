# 06 — Domain Services: Full Method Catalog

## 6.1 Ifconfig (Public API)

```
┌─────────────────────────────────────────────────────────────────┐
│ Ifconfig (Module — Public API)                            │
│                                                                 │
│ DEPENDENCIES (internal only)                                    │
│   RawTextSplitter, HeaderLineParser, LinkLayerParser,           │
│   Ipv4LineParser, Ipv6LineParser, StatisticsParser              │
│                                                                 │
│ PUBLIC METHODS                                                  │
│   .parse(raw_output : String) → Snapshot                        │
│       # 1. RawTextSplitter.split(raw_output) → blocks           │
│       # 2. for each block → parse_block(block)                  │
│       # 3. on success → add to interfaces hash                  │
│       # 4. on MalformedBlockError → append ParseError           │
│       # 5. build Snapshot(interfaces:, errors:)                 │
│       # 6. return snapshot                                      │
│                                                                 │
│ PRIVATE METHODS                                                 │
│   .parse_block(block : RawBlock) → NetworkInterface             │
│       # 1. HeaderLineParser.parse(block.header_line) → {n, f}  │
│       # 2. LinkLayerParser.parse(block) → LinkLayer             │
│       # 3. Ipv4LineParser.parse(block) → Ipv4Config | nil       │
│       # 4. Ipv6LineParser.parse(block) → Array<Ipv6Config>      │
│       # 5. StatisticsParser.parse(block) → InterfaceStatistics  │
│       # 6. assemble NetworkInterface                            │
│       # raises MalformedBlockError on unrecoverable parse       │
└─────────────────────────────────────────────────────────────────┘
```

## 6.2 RawTextSplitter

```
┌─────────────────────────────────────────────────────────────────┐
│ RawTextSplitter (Domain Service)                                │
│                                                                 │
│ VALUE TYPE                                                      │
│   RawBlock:                                                     │
│     start_line : Integer                                        │
│     lines      : Array<String>                                  │
│     #raw → String            # lines.join("\n")                 │
│     #header_line → String    # lines.first                      │
│     #body_lines → Array<String>  # lines[1..]                   │
│     #find_line(pattern : Regexp) → String | nil                 │
│     #find_lines(pattern : Regexp) → Array<String>               │
│     #empty? → Boolean                                           │
│                                                                 │
│ METHODS                                                         │
│   .split(raw : String) → Array<RawBlock>                        │
│       # boundary: line starts at column 0 with non-whitespace   │
│       # blank lines between blocks are discarded                │
│       # handles both Linux and BSD ifconfig formats             │
│                                                                 │
│   .detect_format(raw : String) → Symbol                         │
│       # :linux or :bsd (heuristic from header format)           │
└─────────────────────────────────────────────────────────────────┘
```

## 6.3 HeaderLineParser

```
┌─────────────────────────────────────────────────────────────────┐
│ HeaderLineParser (Domain Service)                               │
│                                                                 │
│ PARSES FORMATS                                                  │
│   Linux: "eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>      │
│           mtu 1500"                                             │
│   BSD:   "en0: flags=8863<UP,BROADCAST,SMART,RUNNING,           │
│           SIMPLEX,MULTICAST> mtu 1500"                          │
│                                                                 │
│ RESULT TYPE                                                     │
│   HeaderResult:                                                 │
│     name  : String                                              │
│     flags : InterfaceFlags                                      │
│                                                                 │
│ METHODS                                                         │
│   .parse(line : String) → HeaderResult                          │
│   .extract_name(line : String) → String                         │
│   .extract_flags_int(line : String) → Integer                   │
│   .extract_flag_names(line : String) → Array<String>            │
│   .extract_mtu(line : String) → Integer                         │
└─────────────────────────────────────────────────────────────────┘
```

## 6.4 LinkLayerParser

```
┌─────────────────────────────────────────────────────────────────┐
│ LinkLayerParser (Domain Service)                                │
│                                                                 │
│ USES: Ronin::Support::Text::Patterns::MAC_ADDR                  │
│                                                                 │
│ PARSES FORMATS                                                  │
│   Linux: "  link/ether aa:bb:cc:dd:ee:ff brd ff:ff:ff:ff:ff:ff"│
│          "  link/loopback 00:00:00:00:00:00 brd ..."           │
│   BSD:   "  ether aa:bb:cc:dd:ee:ff"                           │
│                                                                 │
│ METHODS                                                         │
│   .parse(block : RawBlock) → LinkLayer                          │
│   .extract_encap_type(line : String) → Symbol                   │
│   .extract_mac(line : String) → MacAddress | nil                │
│   .extract_txqueuelen(block : RawBlock) → Integer | nil         │
└─────────────────────────────────────────────────────────────────┘
```

## 6.5 Ipv4LineParser

```
┌─────────────────────────────────────────────────────────────────┐
│ Ipv4LineParser (Domain Service)                                 │
│                                                                 │
│ USES: Ronin::Support::Network::IP                               │
│       Ronin::Support::Text::Patterns::IPV4_ADDR                 │
│                                                                 │
│ PARSES FORMATS                                                  │
│   Linux: "  inet 192.168.1.5  netmask 255.255.255.0            │
│            broadcast 192.168.1.255"                             │
│   BSD:   "  inet 192.168.1.5 netmask 0xffffff00                │
│            broadcast 192.168.1.255"                             │
│                                                                 │
│ METHODS                                                         │
│   .parse(block : RawBlock) → Ipv4Config | nil                   │
│   .extract_address(line : String) → String                      │
│   .extract_netmask(line : String) → String                      │
│   .extract_broadcast(line : String) → String | nil              │
│   .hex_mask?(raw : String) → Boolean                            │
│   .hex_to_dotted(hex : String) → String                         │
└─────────────────────────────────────────────────────────────────┘
```

## 6.6 Ipv6LineParser

```
┌─────────────────────────────────────────────────────────────────┐
│ Ipv6LineParser (Domain Service)                                 │
│                                                                 │
│ USES: Ronin::Support::Network::IP                               │
│       Ronin::Support::Text::Patterns::IPV6_ADDR                 │
│                                                                 │
│ PARSES FORMATS                                                  │
│   "  inet6 fe80::1%eth0  prefixlen 64  scopeid 0x20<link>"     │
│   "  inet6 2001:db8::1   prefixlen 64  scopeid 0x0<global>"    │
│                                                                 │
│ METHODS                                                         │
│   .parse(block : RawBlock) → Array<Ipv6Config>                  │
│   .parse_line(line : String) → Ipv6Config                       │
│   .extract_address(line : String) → String                      │
│   .extract_prefix_length(line : String) → Integer               │
│   .extract_scope(line : String) → Symbol                        │
└─────────────────────────────────────────────────────────────────┘
```

## 6.7 StatisticsParser

```
┌─────────────────────────────────────────────────────────────────┐
│ StatisticsParser (Domain Service)                               │
│                                                                 │
│ PARSES FORMATS                                                  │
│   "  RX packets 1234  bytes 56789 (55.5 KiB)"                  │
│   "  RX errors 0  dropped 0  overruns 0  frame 0"              │
│   "  TX packets 567  bytes 12345 (12.1 KiB)"                   │
│   "  TX errors 0  dropped 0 overruns 0  carrier 0              │
│         collisions 0"                                           │
│                                                                 │
│ METHODS                                                         │
│   .parse(block : RawBlock) → InterfaceStatistics                │
│   .parse_rx_packets(line : String) → Hash                       │
│   .parse_rx_errors(line : String) → Hash                        │
│   .parse_tx_packets(line : String) → Hash                       │
│   .parse_tx_errors(line : String) → Hash                        │
│   .extract_int_after(keyword : String, line : String) → Integer │
└─────────────────────────────────────────────────────────────────┘
```

## 6.8 MaskConverter

```
┌─────────────────────────────────────────────────────────────────┐
│ MaskConverter (Domain Service)                                  │
│                                                                 │
│ PURPOSE: Bridge between ifconfig mask formats and               │
│          ronin-support's CIDR prefix representation             │
│                                                                 │
│ METHODS                                                         │
│   .dotted_to_prefix(mask : String) → Integer                    │
│       # "255.255.255.0" → 24                                   │
│                                                                 │
│   .prefix_to_dotted(prefix : Integer) → String                  │
│       # 24 → "255.255.255.0"                                   │
│                                                                 │
│   .hex_to_prefix(hex : String) → Integer                        │
│       # "0xffffff00" → 24                                      │
│                                                                 │
│   .hex_to_dotted(hex : String) → String                         │
│       # "0xffffff00" → "255.255.255.0"                          │
│                                                                 │
│   .prefix_to_hex(prefix : Integer) → String                     │
│       # 24 → "0xffffff00"                                      │
│                                                                 │
│   .wildcard(prefix : Integer) → String                          │
│       # 24 → "0.0.0.255"                                       │
│                                                                 │
│   .valid_mask?(mask : String) → Boolean                         │
│       # checks contiguous high bits                             │
└─────────────────────────────────────────────────────────────────┘
```
