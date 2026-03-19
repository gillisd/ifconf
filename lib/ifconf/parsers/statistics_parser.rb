module Ifconf
  module Parsers
    # Parses RX/TX packet and error lines from an ifconfig block into an InterfaceStatistics.
    class StatisticsParser
      def self.parse(block)
        rx_packets_line = block.find_line(/RX packets/)
        tx_packets_line = block.find_line(/TX packets/)
        return InterfaceStatistics.zero unless rx_packets_line && tx_packets_line

        rx = build_rx_counters(rx_packets_line, block.find_line(/RX errors/))
        tx = build_tx_counters(tx_packets_line, block.find_line(/TX errors/))
        collisions = extract_collisions(block.find_line(/TX errors/))

        InterfaceStatistics.build(rx: rx, tx: tx, collisions: collisions)
      end

      def self.build_rx_counters(packets_line, errors_line)
        counters = parse_rx_packets(packets_line)
        counters.merge!(parse_rx_errors(errors_line)) if errors_line
        counters
      end

      def self.build_tx_counters(packets_line, errors_line)
        counters = parse_tx_packets(packets_line)
        counters.merge!(parse_tx_errors(errors_line)) if errors_line
        counters
      end

      def self.extract_collisions(tx_errors_line)
        tx_errors_line ? extract_int_after("collisions", tx_errors_line) : 0
      end

      def self.parse_rx_packets(line)
        {
          packets: extract_int_after("packets", line),
          bytes: extract_int_after("bytes", line),
        }
      end

      def self.parse_rx_errors(line)
        {
          errors: extract_int_after("errors", line),
          dropped: extract_int_after("dropped", line),
          overruns: extract_int_after("overruns", line),
          frame: extract_int_after("frame", line),
        }
      end

      def self.parse_tx_packets(line)
        {
          packets: extract_int_after("packets", line),
          bytes: extract_int_after("bytes", line),
        }
      end

      def self.parse_tx_errors(line)
        {
          errors: extract_int_after("errors", line),
          dropped: extract_int_after("dropped", line),
          overruns: extract_int_after("overruns", line),
          carrier: extract_int_after("carrier", line),
        }
      end

      def self.extract_int_after(keyword, line)
        match = line.match(/\b#{Regexp.escape(keyword)}\s+(\d+)/)
        match ? match[1].to_i : 0
      end
    end
  end
end
