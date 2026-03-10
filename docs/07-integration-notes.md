# 07 — Integration Notes

## Boundary Decisions

The parser is a pure function from `String → Snapshot`. It has no dependencies
to inject, no ports to implement, and no adapters to wire. This section
documents the responsibilities the parser deliberately does NOT own, and how
the caller should handle them.

## Shell Execution

The parser accepts a raw text string. The caller obtains it:

```ruby
# Simplest: backtick or Open3
raw = `ifconfig -a`

# With error handling:
require 'open3'
stdout, stderr, status = Open3.capture3('/sbin/ifconfig', '-a')
raise "ifconfig failed (#{status.exitstatus}): #{stderr}" unless status.success?

snapshot = Ifconfig.parse(stdout)
```

If the caller needs a reusable gateway abstraction for testing, they can build
one — but the parser doesn't require it.

## Persistence

The parser returns a `Snapshot` value. The caller decides what to do with it:

```ruby
# Option 1: Don't persist (one-shot inspection)
snapshot = Ifconfig.parse(raw)
puts snapshot.operational.map(&:name)

# Option 2: Simple in-memory history
history = []
history << Ifconfig.parse(raw)

# Option 3: Serialize to JSON/YAML
File.write("snapshot.json", snapshot.to_h.to_json)

# Option 4: Wrap in a repository if you need one
class SnapshotStore
  def initialize = @store = {}
  def save(s)    = @store[s.captured_at] = s
  def latest     = @store.values.max_by(&:captured_at)
end
```

## Diffing / Comparison

Comparing two snapshots is a caller concern. A simple approach:

```ruby
old_snap = Ifconfig.parse(old_raw)
new_snap = Ifconfig.parse(new_raw)

added   = new_snap.names - old_snap.names
removed = old_snap.names - new_snap.names
common  = old_snap.names & new_snap.names

common.each do |name|
  old_iface = old_snap[name]
  new_iface = new_snap[name]
  # compare flags, IPs, statistics, etc.
end
```

If diffing becomes complex, extract a `SnapshotDiff` value object — but let
the use case drive it rather than pre-building infrastructure.

## Error Handling

Parse errors are collected on `Snapshot#errors` as `ParseError` value objects.
The caller decides the policy:

```ruby
snapshot = Ifconfig.parse(raw)

# Strict: fail if any errors
raise "Parse errors: #{snapshot.errors.map(&:message)}" if snapshot.errors?

# Lenient: log and continue
snapshot.errors.each { |e| logger.warn(e.message) }

# Filtered: only care about hard errors
snapshot.hard_errors.each { |e| logger.error(e.message) }
```
