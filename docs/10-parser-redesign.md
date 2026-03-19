# 10 — Parser Redesign: Line Value Objects

## Problem

The five `*Parser` classes under `Ifconf::Parsers` are stateless singletons
that regex-match lines and build domain objects. They are not parsers in any
canonical sense — they maintain no state, consume no stream, and implement no
grammar. Their name sets the wrong expectation.

Rule 6 no longer allows the "Parser" suffix. The reviewer's observation: these
classes look like recursive descent parsers but aren't — they are regex-based
field extractors with factory methods whose specs test the constructed objects
rather than the extraction behavior.

## Ubiquitous Language

| Term | Definition |
|------|------------|
| **HeaderLine** | The first line of an ifconfig block. Contains the interface name, flags bitmask, flag names, and MTU. Example: `eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500` |
| **Ipv4Line** | An `inet` line within a block. Contains the IPv4 address, netmask (dotted or hex), and optional broadcast address. Example: `inet 192.168.1.42  netmask 255.255.255.0  broadcast 192.168.1.255` |
| **Ipv6Line** | An `inet6` line within a block. Contains the IPv6 address, prefix length, and scope. Example: `inet6 fe80::a00:27ff:fe4e:66a1  prefixlen 64  scopeid 0x20<link>` |
| **LinkLayerLine** | An `ether` or `loop` line within a block. Contains the encapsulation type, optional MAC address, and optional TX queue length. Example: `ether 08:00:27:4e:66:a1  txqueuelen 1000  (Ethernet)` |
| **StatisticsGroup** | The set of RX/TX statistics lines within a block. Spans 4 lines (RX packets, RX errors, TX packets, TX errors). Unlike the others, this is a group of lines, not a single line. |
| **RawBlock** | A dumb container of text lines for one interface. Has no knowledge of ifconfig format. Offers generic line-finding utilities. |
| **MaskConverter** | A pure utility module for converting between dotted-decimal, hex, and CIDR prefix representations of subnet masks. Application logic, not a domain concept. |

Terms NOT used:
- **Parser** — not used for these components. They do not parse a grammar.
- **Extractor** — considered and rejected. An extractor is an "-or" suffix,
  and these components are things (lines), not actions (extractions).

### Name Migration Map

| Old class name (spec-skeleton, CLAUDE.md) | New class name |
|-------------------------------------------|---------------|
| `Ifconf::Parsers::HeaderLineParser` | `Ifconf::Parsers::HeaderLine` |
| `Ifconf::Parsers::Ipv4LineParser` | `Ifconf::Parsers::Ipv4Line` |
| `Ifconf::Parsers::Ipv6LineParser` | `Ifconf::Parsers::Ipv6Line` |
| `Ifconf::Parsers::LinkLayerParser` | `Ifconf::Parsers::LinkLayerLine` |
| `Ifconf::Parsers::StatisticsParser` | `Ifconf::Parsers::StatisticsGroup` |

The spec skeleton (`spec-skeleton.yml`) currently references the old names.
It must be updated as part of this redesign — see Migration section.

## Design

### Core Idea: Lines Are Domain Concepts

Each line type in ifconfig output is a real thing with fields and structure.
A header line IS something — it has a name, flags, and an MTU. The current
code treats these as actions ("parse a header line") rather than things ("a
header line"). The fix: model them as frozen value objects.

### Two-Phase Pipeline (Split Phase)

The current code combines extraction and domain object construction in a
single step. The redesign separates them:

**Phase 1 — Extraction:** Text to line value objects. Each line object wraps
a string, extracts fields via regex on construction, and exposes them as
readers. It knows nothing about domain objects. It is frozen after
construction.

**Phase 2 — Construction:** Line value objects to domain objects. The
`Ifconf.parse` (`Ifconf.parse_block`) reads fields from line objects and hands
them to domain object factories (`.build`, `.parse`). This is the only place
domain objects are assembled.

This is an intentional architectural change from the current single-phase
design described in the spec skeleton. The spec skeleton must be updated to
reflect this split. The observable behavior (input text produces the same
Snapshot) does not change — only the internal structure does.

This separation means:
- Line objects can be tested independently (give text, check fields)
- Domain object construction can be tested independently (give fields, check objects)
- `Ifconf.parse` is a thin assembly function with no regex knowledge

### Anti-Corruption Layer

In DDD terms, the line value objects form the Anti-Corruption Layer between
the foreign bounded context (ifconfig text output) and our domain model
(NetworkInterface, Ipv4Config, etc.). They translate the external
representation into a clean intermediate form.

## Component Specifications

### HeaderLine

Constructed from a single line string. Extracts on construction. Frozen.

**Fields:**
- `name` — String, the interface name (e.g., `"eth0"`)
- `flags_int` — Integer, the raw flags bitmask (e.g., `4163`)
- `flag_names` — Array of String, the symbolic flag names (e.g., `["UP", "BROADCAST"]`)
- `mtu` — Integer, the MTU value (e.g., `1500`)

**Construction:** `HeaderLine.new(line)` where `line` is a string.

**Errors:** Raises `MalformedBlockError` if the line lacks a `flags=` pattern
or an `mtu` value.

### Ipv4Line

Constructed from a single `inet` line string. Extracts on construction. Frozen.

**Fields:**
- `address` — String, the raw IPv4 address (e.g., `"192.168.1.42"`)
- `netmask` — String, the raw netmask, dotted or hex (e.g., `"255.255.255.0"` or `"0xffffff00"`)
- `prefix` — Integer, the CIDR prefix length, derived from netmask via MaskConverter
- `broadcast` — String or nil, the raw broadcast address

**Construction:** `Ipv4Line.new(line)` where `line` is an `inet` line string.

**Errors:** Raises `MalformedBlockError` if the line lacks a `netmask` field.

**Dependencies:** Ipv4Line depends on `MaskConverter` (a sibling in the
Parsers namespace) to derive the prefix from the raw netmask. It does NOT
depend on ronin-support. The address and broadcast fields are raw strings,
not `Network::IP` objects — `Ifconf.parse` builds those.

**Note on hex netmasks:** The spec skeleton (v1 scope) originally listed hex
netmasks as out of scope. The implementation already supports them via
`MaskConverter.to_prefix`, and the existing specs test them. This design
retains that support.

### Ipv6Line

Constructed from a single `inet6` line string. Extracts on construction. Frozen.

**Fields:**
- `address` — String, the raw IPv6 address with zone ID stripped
- `prefix_length` — Integer
- `scope_id` — Symbol (`:link`, `:global`, `:host`) or nil

**Construction:** `Ipv6Line.new(line)` where `line` is an `inet6` line string.

**Errors:** Raises `MalformedBlockError` if the line lacks a `prefixlen` field.

**scope_id normalization:** The raw scopeid text (e.g., `"link"` from
`scopeid 0x20<link>`) is normalized via `downcase.to_sym` and filtered against
`KNOWN_SCOPES` (`:link`, `:global`, `:host`). Unrecognized scopes (e.g.,
`"site"`) become nil. Absent scopeid is nil. This is text normalization, not
classification — the line object reports what the text says.

When `scope_id` is nil, `Ipv6Config.build` derives scope from the address
(which it already does: `scope ||= derive_scope(address)`).

**Dependencies:** None. Ipv6Line has zero ronin-support dependency. It
extracts only what the regex can see. Address-based scope derivation is
`Ipv6Config.build`'s responsibility, not Ipv6Line's.

**Evidence:** Reference repos (mail, nokogiri, facter, netaddr) all show
the same pattern: the text-parsing layer extracts literal strings only.
Classification happens in a separate, higher layer. Facter specifically
ignores scope text from system output and derives scope from the address
in its classification layer.

### LinkLayerLine

Constructed from a `RawBlock`. Unlike the single-line types, the link layer
needs to search the block for the ether/loop line AND scan for txqueuelen
across all lines.

**Fields:**
- `encapsulation` — String, the raw encapsulation name (e.g., `"Ethernet"`, `"Local Loopback"`)
- `mac` — String or nil, the raw MAC address string
- `tx_queue_len` — Integer or nil

**Construction:** `LinkLayerLine.new(block)` where `block` is a `RawBlock`.

**Errors:** Raises `MalformedBlockError` if an ether keyword is present but
the MAC address is corrupted.

**Dependencies:** LinkLayerLine depends on ronin-support
(`Ronin::Support::Text::Patterns::MAC_ADDR`) to validate that a MAC address
on an ether line is well-formed before exposing it as a raw string. This is
needed to raise `MalformedBlockError` on corrupted MACs.

**Note:** Returns `encapsulation: "Unknown"` when no ether/loop line is
found. The `mac` field is a raw string, not a `MacAddress` — the
`Ifconf.parse` handles construction.

### StatisticsGroup

Constructed from a `RawBlock`. Reads the 4 statistics lines (RX packets,
RX errors, TX packets, TX errors) and extracts all counters.

**Fields:**
- `receive` — Hash with keys `:packets`, `:bytes`, `:errors`, `:dropped`, `:overruns`, `:frame`
- `transmit` — Hash with keys `:packets`, `:bytes`, `:errors`, `:dropped`, `:overruns`, `:carrier`
- `collisions` — Integer
- `present?` — Boolean, false when no RX/TX packets lines were found

**Construction:** `StatisticsGroup.new(block)` where `block` is a `RawBlock`.

**Errors:** None. Missing lines result in zero counters, not errors.

**Spec skeleton divergence:** The spec skeleton specifies that missing RX/TX
packets lines should raise `MalformedBlockError`. The current implementation
silently returns zero counters instead. This design follows the current
implementation behavior. The spec skeleton should be updated to match.

**Rationale for `present?`:** Distinguishes "no stats lines found" from "all
counters are zero." This is a new predicate not in the spec skeleton. The
`Ifconf.parse` uses it to decide between `InterfaceStatistics.zero` and
`InterfaceStatistics.build(...)`. The spec skeleton should be updated to
include this predicate.

### Ifconf.parse Responsibilities

`Ifconf.parse_block` becomes a thin assembly function. Its responsibilities:

1. Construct line value objects from the block's text
2. Read extracted fields from line objects
3. Build domain objects from those fields using their factories
4. Assemble the `NetworkInterface`

`Ifconf.parse` is the ONLY place where domain objects are constructed from
line data. It depends on ronin-support (for `Network::IP`, `MacAddress`) and
on all domain object factories.

Private helper methods on `Ifconf`:
- `find_ipv4_line(block)` — finds the inet line, returns `Ipv4Line` or nil
- `find_ipv6_lines(block)` — finds all inet6 lines, returns array of `Ipv6Line`
- `build_mac(raw)` — `MacAddress.parse(raw)` or nil
- `build_ipv4(line)` — `Ipv4Config.build(...)` or `NullIpv4Config.new`
- `build_statistics(group)` — `InterfaceStatistics.build(...)` or `.zero`

## Architectural Consistency

The five line types share a common pattern with two documented variations in
construction input:

| Aspect | HeaderLine | Ipv4Line | Ipv6Line | LinkLayerLine | StatisticsGroup |
|--------|-----------|----------|----------|--------------|----------------|
| Constructed from | String | String | String | RawBlock | RawBlock |
| Extracts via | Regex | Regex | Regex | Regex | Regex |
| Exposes | attr_reader | attr_reader | attr_reader | attr_reader | attr_reader + `present?` |
| Builds domain objects | No | No | No | No | No |
| Frozen after construction | Yes | Yes | Yes | Yes | Yes |
| Depends on MaskConverter | No | Yes | No | No | No |
| Depends on ronin-support | No | No | No | Yes (MAC_ADDR) | No |

**Construction input variation:** HeaderLine, Ipv4Line, and Ipv6Line take a
single line string. LinkLayerLine and StatisticsGroup take a RawBlock because
they need to search multiple lines. This is a justified inconsistency —
single-line extraction has a different shape than multi-line extraction.

**ronin-support dependency:** Only LinkLayerLine depends on ronin-support
(for `MAC_ADDR` regex validation). All other line objects are pure Ruby.

`MaskConverter` remains a module with `module_function` because it IS different:
it's application logic (math utilities), not a domain concept (a thing in the
ifconfig output). The inconsistency is intentional.

## File Layout

```
lib/ifconf/parsers/
  raw_text_splitter.rb     # UNCHANGED -- RawBlock, RawTextSplitter, BlockAccumulator
  header_line.rb           # NEW -- replaces header_line_parser.rb
  ipv4_line.rb             # NEW -- replaces ipv4_line_parser.rb
  ipv6_line.rb             # NEW -- replaces ipv6_line_parser.rb
  link_layer_line.rb       # NEW -- replaces link_layer_parser.rb
  statistics_group.rb      # NEW -- replaces statistics_parser.rb
  mask_converter.rb        # UNCHANGED

spec/ifconf/parsers/
  raw_text_splitter_spec.rb    # UNCHANGED
  header_line_spec.rb          # NEW -- replaces header_line_parser_spec.rb
  ipv4_line_spec.rb            # NEW -- replaces ipv4_line_parser_spec.rb
  ipv6_line_spec.rb            # NEW -- replaces ipv6_line_parser_spec.rb
  link_layer_line_spec.rb      # NEW -- replaces link_layer_parser_spec.rb
  statistics_group_spec.rb     # NEW -- replaces statistics_parser_spec.rb
  mask_converter_spec.rb       # UNCHANGED
```

Zeitwerk mapping:
- `lib/ifconf/parsers/header_line.rb` -> `Ifconf::Parsers::HeaderLine`
- `lib/ifconf/parsers/statistics_group.rb` -> `Ifconf::Parsers::StatisticsGroup`
- etc.

## Spec Focus

Line object specs test extraction from text -- not domain object attributes.
The spec tests the line object's own fields, not what a domain object built
from those fields looks like.

Integration tests (`parse_pipeline_spec.rb`) continue to test the full
pipeline from raw text to domain objects.

## Migration

The migration updates documentation FIRST (step 1), then implements one line
type per commit. `Ifconf.parse` changes incrementally with each step — not
deferred to the end.

### Step 0: Update spec skeleton and CLAUDE.md

Update `spec-skeleton.yml` to reflect the new class names and the split-phase
architecture. Update `CLAUDE.md` file layout. This must happen FIRST so that
spec-first development (rule 7) works against accurate documentation.

Key spec skeleton changes:
- Rename all five parser sections to new names
- Change behavioral descriptions from "returns Ipv4Config" to "exposes raw
  address, netmask, prefix, and broadcast fields"
- Move "absent" test cases (no inet line, no inet6 lines) and "two inet
  lines" test case from parser sections to `Ifconf.parse` section
- Update StatisticsGroup error behavior to match implementation (zero
  counters, not MalformedBlockError)
- Add `present?` predicate to StatisticsGroup section
- Remove "hex netmasks out of scope for v1" — already implemented

### Steps 1-5: One line type per commit

For each line type (HeaderLine, Ipv4Line, Ipv6Line, LinkLayerLine,
StatisticsGroup):

1. Write the new spec file testing field extraction from text
2. Create the new implementation file (frozen value object)
3. Update `Ifconf.parse` call to use the new line object AND update
   construction to read fields from the line object
4. Delete the old `*_parser.rb` and `*_parser_spec.rb` files
5. Run full suite and rubocop

`Ifconf.parse` changes IN THE SAME COMMIT as each line type. This avoids
dead code and keeps the suite green at every commit.

### Step 6: Ifconf.parse cleanup

Extract the private helper methods (`find_ipv4_line`, `build_mac`, etc.) if
they haven't already been extracted during steps 1-5.

### Step 7: Final documentation pass

Update `revised-masterplan.md` and any remaining doc references.

## Decisions

- **Line objects expose raw strings, not domain types.** `Ifconf.parse`
  builds `Network::IP`, `MacAddress`, etc. This keeps line objects free of
  ronin-support dependencies (LinkLayerLine is the one exception, for MAC
  validation via `MAC_ADDR`).

- **Ipv4Line and Ipv6Line are constructed from strings, not RawBlocks.**
  `Ifconf.parse` finds the right line(s) in the block and passes the string.
  This keeps line objects focused on a single line.

- **LinkLayerLine and StatisticsGroup are constructed from RawBlocks.**
  They need to search multiple lines, so they receive the whole block.

- **StatisticsGroup, not StatisticsLine.** It reads 4 lines, not 1. The name
  reflects that.

- **`present?` on StatisticsGroup.** Distinguishes "no stats lines found"
  from "all counters are zero." `Ifconf.parse` uses this to decide whether
  to build `InterfaceStatistics.zero` or `InterfaceStatistics.build(...)`.

- **The `Parsers::` namespace stays.** It's a grouping namespace for the text
  processing layer. The components inside are no longer called "parsers" but
  the namespace groups everything related to reading ifconfig text. Renaming
  it would change every require path, Zeitwerk mapping, and spec describe
  block for marginal naming benefit. This is a pragmatic choice, not a DDD
  endorsement of the name.

- **Ipv6Line exposes `scope_id`, not `scope`.** It reports what the text
  says (`:link`, `:global`, `:host`) or nil if scopeid is absent/unrecognized.
  Scope derivation from the address is `Ipv6Config.build`'s responsibility.
  This eliminates Ipv6Line's ronin-support dependency and follows the ACL
  pattern from reference repos (mail, nokogiri, facter).
