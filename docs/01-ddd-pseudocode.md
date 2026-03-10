# 01 — DDD Pseudocode Design

## 1. Value Objects

These are immutable, identity-less objects defined by their attributes.

```pseudo
ValueObject MacAddress:
    octets: String            # "aa:bb:cc:dd:ee:ff"

    invariant:
        octets matches /^([0-9a-f]{2}:){5}[0-9a-f]{2}$/i

    equals(other):
        return self.octets.lower() == other.octets.lower()


ValueObject IpAddress:
    address: String
    version: Enum(V4, V6)

    invariant:
        if version == V4 → address matches IPv4 pattern
        if version == V6 → address matches IPv6 pattern


ValueObject SubnetMask:
    mask: String
    prefixLength: Integer     # e.g. 24

    invariant:
        prefixLength in [0..128]


ValueObject NetworkCidr:
    address: IpAddress
    mask: SubnetMask

    broadcastAddress(): IpAddress
        # derived from address + mask


ValueObject InterfaceStatistics:
    rxPackets:  Integer
    txPackets:  Integer
    rxBytes:    Integer
    txBytes:    Integer
    rxErrors:   Integer
    txErrors:   Integer
    rxDropped:  Integer
    txDropped:  Integer
    collisions: Integer

    invariant:
        all fields >= 0


ValueObject InterfaceFlags:
    flags: Set<Enum(UP, BROADCAST, RUNNING, MULTICAST, LOOPBACK, PROMISC, NOARP)>
    mtu:   Integer

    isUp():      return UP in flags
    isLoopback(): return LOOPBACK in flags


ValueObject LinkLayer:
    encapsulation: Enum(ETHERNET, LOOPBACK, TUNNEL, PPP, UNKNOWN)
    hardwareAddress: Optional<MacAddress>
    txQueueLength: Optional<Integer>


ValueObject ParseError:
    rawFragment: String
    reason:      String
    lineNumber:  Integer
    severity:    Enum(WARNING, ERROR)

    invariant:
        lineNumber >= 0
```

## 2. Entity (has identity)

```pseudo
Entity NetworkInterface:
    identity:
        name: String                  # "eth0", "lo", "wlan0"

    properties:
        flags:      InterfaceFlags
        linkLayer:  LinkLayer
        ipv4Config: Optional<NetworkCidr>
        ipv6Config: Optional<NetworkCidr>
        broadcast:  Optional<IpAddress>
        statistics: InterfaceStatistics

    isOperational(): Boolean
        return flags.isUp() AND statistics.txErrors == 0

    hasIpConnectivity(): Boolean
        return ipv4Config != None OR ipv6Config != None

    equals(other):
        return self.name == other.name   # identity-based equality
```

## 3. Snapshot (Result Object)

```pseudo
Snapshot:
    capturedAt:  Timestamp
    interfaces:  Map<String, NetworkInterface>  # keyed by name
    errors:      List<ParseError>               # non-fatal failures

    invariant:
        no duplicate interface names

    findByName(name: String): Optional<NetworkInterface>
        return interfaces.get(name)

    operationalInterfaces(): List<NetworkInterface>
        return interfaces.values().filter(i → i.isOperational())

    withIp(): List<NetworkInterface>
        return interfaces.values().filter(i → i.hasIpConnectivity())

    loopback(): Optional<NetworkInterface>
        return interfaces.values().find(i → i.flags.isLoopback())
```

## 4. Error Reporting

Non-fatal parse failures are collected as `ParseError` value objects on the
`Snapshot` result. There is no event bus and no subscribers — the caller
inspects `snapshot.errors` directly after parsing.

```pseudo
# Caller-side error handling:
snapshot = Ifconfig.parse(rawOutput)

for each error in snapshot.errors:
    log(error.severity, error.reason,
        line: error.lineNumber,
        fragment: error.rawFragment)
```

## 5. Parser — Public API

```pseudo
Module Ifconfig:

    .parse(rawOutput: String): Snapshot

        blocks ← RawTextSplitter.split(rawOutput)
        interfaces ← empty Map
        errors ← empty List

        for each block in blocks:
            try:
                iface ← parseBlock(block)
                interfaces.put(iface.name, iface)
            catch MalformedBlockError as e:
                errors.append(ParseError(
                    rawFragment = block.raw,
                    reason      = e.message,
                    lineNumber  = block.startLine,
                    severity    = ERROR
                ))

        return Snapshot(
            capturedAt = now(),
            interfaces = interfaces,
            errors     = errors
        )

    private .parseBlock(block: RawBlock): NetworkInterface

        header    ← HeaderLineParser.parse(block.headerLine)
        linkLayer ← LinkLayerParser.parse(block)
        ipv4      ← Ipv4LineParser.extract(block)
        ipv6      ← Ipv6LineParser.extract(block)
        stats     ← StatisticsParser.extract(block)

        return NetworkInterface(
            name       = header.name,
            flags      = header.flags,
            linkLayer  = linkLayer,
            ipv4Config = ipv4,
            ipv6Config = ipv6,
            broadcast  = ipv4.broadcastAddress() if ipv4 else None,
            statistics = stats
        )
```

## 6. Supporting Services

```pseudo
Service RawTextSplitter:
    .split(raw: String): List<RawBlock>

        lines ← raw.splitLines()
        blocks ← []
        current ← null

        for i, line in enumerate(lines):
            if line is not empty AND line[0] is not whitespace:
                if current != null → blocks.append(current)
                current ← RawBlock(startLine = i, lines = [line])
            else if current != null:
                current.lines.append(line)

        if current != null → blocks.append(current)
        return blocks


ValueObject RawBlock:
    startLine: Integer
    lines: List<String>
    raw(): return lines.join("\n")
    headerLine(): return lines[0]
    bodyLines(): return lines[1..]
    findLine(pattern): return lines.find(l → l matches pattern)


Service HeaderLineParser:
    .parse(line: String): (name: String, flags: InterfaceFlags)

        name ← line.substringBefore(":")
        flagInt ← extractIntBetween("flags=", "<", line)
        flagNames ← extractBetween("<", ">", line).split(",")
        mtu ← extractIntAfter("mtu", line)

        return (
            name  = name.trim(),
            flags = InterfaceFlags(
                flags = flagNames.map(s → InterfaceFlagEnum.from(s)),
                mtu   = mtu
            )
        )


Service Ipv4LineParser:
    .extract(block: RawBlock): Optional<NetworkCidr>
        line ← block.findLine("inet ")
        if line == null → return None

        addr ← extractAfter("inet", line)
        mask ← extractAfter("netmask", line)

        return NetworkCidr(
            address = IpAddress(addr, V4),
            mask    = SubnetMask(mask, maskToPrefixLength(mask))
        )


Service StatisticsParser:
    .extract(block: RawBlock): InterfaceStatistics
        rx ← block.findLine("RX packets")
        tx ← block.findLine("TX packets")
        rxb ← block.findLine("RX bytes")
        txb ← block.findLine("TX bytes")

        return InterfaceStatistics(
            rxPackets  = extractIntAfter("RX packets", rx),
            txPackets  = extractIntAfter("TX packets", tx),
            rxBytes    = extractIntAfter("bytes", rxb),
            txBytes    = extractIntAfter("bytes", txb),
            rxErrors   = extractIntAfter("errors", rx),
            txErrors   = extractIntAfter("errors", tx),
            rxDropped  = extractIntAfter("dropped", rx),
            txDropped  = extractIntAfter("dropped", tx),
            collisions = extractIntAfter("collisions", tx)
        )
```
