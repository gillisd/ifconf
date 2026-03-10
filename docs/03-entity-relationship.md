# 03 — Entity Relationship Diagram

```
                          ┌──────────────────────────┐
                          │   Snapshot               │
                          │   (Result Object)         │
                          │                          │
                          │   1 ──────── * ┐         │
                          │   1 ──── * ┐   │         │
                          └──────┬─────┼───┼─────────┘
                                 │     │   │
                      errors ────┘     │   └──── contains
                                 │     │
                                 ▼     ▼
                  ┌──────────────┐  ┌──────────────────────────┐
                  │  ParseError  │  │   NetworkInterface       │
                  │  (Val Obj)   │  │   (Entity)               │
                  │              │  │                          │
                  │  raw_fragment│  │   identity: name         │
                  │  reason      │  └──┬───┬───┬───┬───┬───┬───┘
                  │  line_number │     │   │   │   │   │   │
                  │  severity    │     │   │   │   │   │   │
                  └──────────────┘     │   │   │   │   │   │
               ┌───────────────────────┘   │   │   │   │   └─────────────┐
               ▼                           ▼   │   │   ▼                 ▼
    ┌─────────────────┐  ┌──────────┐      │   │ ┌──────────┐  ┌──────────────┐
    │ InterfaceFlags  │  │LinkLayer │      │   │ │Ipv4Config│  │InterfaceStats│
    │ (Value Object)  │  │(Val Obj) │      │   │ │(Val Obj) │  │ (Value Obj)  │
    └─────────────────┘  └────┬─────┘      │   │ └────┬─────┘  └──────────────┘
                              │            │   │      │
                              ▼            │   │      ▼
                      ┌───────────┐        │   │   ┌──────────┐
                      │MacAddress │        │   │   │IpAddress │◄── Ronin::Support::Network::IP
                      │(Val Obj)  │        │   │   │(Val Obj) │
                      └───────────┘        │   │   └────┬─────┘
                                           │   │        │ used by
                                           ▼   ▼        ▼
                                    ┌──────────┐  ┌──────────┐
                                    │Ipv6Config│  │SubnetMask│
                                    │(Val Obj) │  │(Val Obj) │
                                    └──────────┘  └──────────┘
```

## Cardinality Summary

| Parent | Child | Cardinality |
|---|---|---|
| Snapshot | NetworkInterface | 1 → 0..* |
| Snapshot | ParseError | 1 → 0..* |
| NetworkInterface | InterfaceFlags | 1 → 1 |
| NetworkInterface | LinkLayer | 1 → 1 |
| NetworkInterface | Ipv4Config | 1 → 0..1 |
| NetworkInterface | Ipv6Config | 1 → 0..* |
| NetworkInterface | InterfaceStatistics | 1 → 1 |
| LinkLayer | MacAddress | 1 → 0..1 |
| Ipv4Config | IpAddress | 1 → 1 (address) + 0..1 (broadcast) |
| Ipv4Config | SubnetMask | 1 → 1 |
| Ipv6Config | IpAddress | 1 → 1 |

## Service Dependencies

```
  Ifconfig
    ├── RawTextSplitter
    ├── HeaderLineParser
    ├── LinkLayerParser
    ├── Ipv4LineParser
    ├── Ipv6LineParser
    ├── StatisticsParser
    └── MaskConverter
```
