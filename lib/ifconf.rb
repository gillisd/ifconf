require "zeitwerk"

require "ronin/support/network"

# Parses Linux ifconfig output into a rich domain model of network interfaces.
module Ifconf
  Network = Ronin::Support::Network

  @loader = Zeitwerk::Loader.for_gem
  @loader.ignore("#{__dir__}/ifconf/errors.rb")
  @loader.setup

  def self.loader
    @loader
  end

  def self.parse(raw_output)
    blocks = Parsers::RawTextSplitter.split(raw_output)
    interfaces = []
    errors = []

    blocks.each do |block|
      iface = parse_block(block)
      interfaces << iface
    rescue MalformedBlockError => e
      errors << ParseError.build(
        raw: block.raw,
        reason: e.message,
        line: block.start_line,
        severity: :error,
      )
    end

    Snapshot.build(interfaces: interfaces, errors: errors)
  end

  def self.parse_block(block)
    header = Parsers::HeaderLine.new(block.header_line)

    NetworkInterface.build(
      name: header.name,
      flags: build_flags(header),
      link_layer: build_link_layer(block),
      ipv4_config: build_ipv4(block),
      ipv6_configs: build_ipv6_configs(block),
      statistics: build_statistics(block),
    )
  end

  def self.build_flags(header)
    InterfaceFlags.parse(header.flags_int, header.flag_names, header.mtu)
  end

  def self.build_link_layer(block)
    link = Parsers::LinkLayerLine.new(block)
    LinkLayer.build(link.encapsulation, build_mac(link.mac), link.tx_queue_len)
  end

  def self.find_ipv4_line(block)
    line = block.find_line(Parsers::Ipv4Line::INET_PATTERN)
    line ? Parsers::Ipv4Line.new(line) : nil
  end

  def self.build_ipv4(block)
    ipv4 = find_ipv4_line(block)
    return nil unless ipv4

    Ipv4Config.build(addr: ipv4.address, prefix: ipv4.prefix, bcast: ipv4.broadcast)
  rescue Network::InvalidIP => e
    raise MalformedBlockError.new(e.message, raw_text: block.raw)
  end

  def self.build_ipv6_configs(block)
    block.find_lines(Parsers::Ipv6Line::INET6_PATTERN).map do |line|
      ipv6 = Parsers::Ipv6Line.new(line)
      Ipv6Config.build(addr: ipv6.address, prefix: ipv6.prefix_length, scope: ipv6.scope_id)
    rescue Network::InvalidIP => e
      raise MalformedBlockError.new(e.message, raw_text: line)
    end
  end

  def self.build_mac(raw)
    raw ? MacAddress.parse(raw) : nil
  end

  def self.build_statistics(block)
    group = Parsers::StatisticsGroup.new(block)
    return InterfaceStatistics.zero unless group.present?

    InterfaceStatistics.build(rx: group.receive, tx: group.transmit, collisions: group.collisions)
  end

  private_class_method :parse_block, :find_ipv4_line, :build_ipv4,
                       :build_ipv6_configs, :build_mac, :build_statistics,
                       :build_flags, :build_link_layer
end

require_relative "ifconf/errors"
