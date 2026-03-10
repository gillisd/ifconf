# frozen_string_literal: true

module Ifconfig
  module Parsers
    class StatisticsParser
      def self.parse(block)
        rx_packets_line = block.find_line(/RX packets/)
        raise MalformedBlockError.new(
          "no RX packets line found in block",
          raw_text: block.raw
        ) unless rx_packets_line

        tx_packets_line = block.find_line(/TX packets/)
        raise MalformedBlockError.new(
          "no TX packets line found in block",
          raw_text: block.raw
        ) unless tx_packets_line

        rx_errors_line = block.find_line(/RX errors/)
        tx_errors_line = block.find_line(/TX errors/)

        rx = parse_rx_packets(rx_packets_line)
        tx = parse_tx_packets(tx_packets_line)

        if rx_errors_line
          rx_errs = parse_rx_errors(rx_errors_line)
          rx.merge!(rx_errs)
        end

        if tx_errors_line
          tx_errs = parse_tx_errors(tx_errors_line)
          tx.merge!(tx_errs)
        end

        collisions = tx_errors_line ? extract_int_after("collisions", tx_errors_line) : 0

        InterfaceStatistics.build(rx: rx, tx: tx, collisions: collisions)
      end

      def self.parse_rx_packets(line)
        {
          packets: extract_int_after("packets", line),
          bytes: extract_int_after("bytes", line)
        }
      end

      def self.parse_rx_errors(line)
        {
          errors: extract_int_after("errors", line),
          dropped: extract_int_after("dropped", line),
          overruns: extract_int_after("overruns", line),
          frame: extract_int_after("frame", line)
        }
      end

      def self.parse_tx_packets(line)
        {
          packets: extract_int_after("packets", line),
          bytes: extract_int_after("bytes", line)
        }
      end

      def self.parse_tx_errors(line)
        {
          errors: extract_int_after("errors", line),
          dropped: extract_int_after("dropped", line),
          overruns: extract_int_after("overruns", line),
          carrier: extract_int_after("carrier", line)
        }
      end

      def self.extract_int_after(keyword, line)
        match = line.match(/\b#{Regexp.escape(keyword)}\s+(\d+)/)
        match ? match[1].to_i : 0
      end
    end
  end
end
