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
    name, flags = Parsers::HeaderLineParser.parse(block.header_line)
    link_layer = Parsers::LinkLayerParser.parse(block)
    ipv4_config = Parsers::Ipv4LineParser.parse(block)
    ipv6_configs = Parsers::Ipv6LineParser.parse(block)
    statistics = Parsers::StatisticsParser.parse(block)

    NetworkInterface.build(
      name: name,
      flags: flags,
      link_layer: link_layer,
      ipv4_config: ipv4_config,
      ipv6_configs: ipv6_configs,
      statistics: statistics,
    )
  end

  private_class_method :parse_block
end

require_relative "ifconf/errors"
