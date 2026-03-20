module Ifconf
  module Parsers
    # Frozen value object wrapping the RX/TX statistics lines from an ifconfig block.
    # Extracts receive and transmit counters as hashes, plus collisions.
    class StatisticsGroup
      ZERO_RX = { packets: 0, bytes: 0, errors: 0, dropped: 0, overruns: 0, frame: 0 }.freeze
      ZERO_TX = { packets: 0, bytes: 0, errors: 0, dropped: 0, overruns: 0, carrier: 0 }.freeze

      attr_reader :receive, :transmit, :collisions

      def initialize(block)
        extract_from(block)
        freeze
      end

      def present?
        @present
      end

      private

      def extract_from(block)
        rx_line = block.find_line(/RX packets/)
        tx_line = block.find_line(/TX packets/)
        return apply_zero_counters unless rx_line && tx_line

        @receive = build_receive(rx_line, block.find_line(/RX errors/))
        @transmit = build_transmit(tx_line, block.find_line(/TX errors/))
        @collisions = extract_collisions(block.find_line(/TX errors/))
        @present = true
      end

      def apply_zero_counters
        @receive = ZERO_RX.dup
        @transmit = ZERO_TX.dup
        @collisions = 0
        @present = false
      end

      def build_receive(packets_line, errors_line)
        counters = parse_packets(packets_line)
        counters.merge!(parse_rx_errors(errors_line)) if errors_line
        { **ZERO_RX, **counters }
      end

      def build_transmit(packets_line, errors_line)
        counters = parse_packets(packets_line)
        counters.merge!(parse_tx_errors(errors_line)) if errors_line
        { **ZERO_TX, **counters }
      end

      def parse_packets(line)
        {
          packets: extract_int_after("packets", line),
          bytes: extract_int_after("bytes", line),
        }
      end

      def parse_rx_errors(line)
        {
          errors: extract_int_after("errors", line),
          dropped: extract_int_after("dropped", line),
          overruns: extract_int_after("overruns", line),
          frame: extract_int_after("frame", line),
        }
      end

      def parse_tx_errors(line)
        {
          errors: extract_int_after("errors", line),
          dropped: extract_int_after("dropped", line),
          overruns: extract_int_after("overruns", line),
          carrier: extract_int_after("carrier", line),
        }
      end

      def extract_collisions(tx_errors_line)
        tx_errors_line ? extract_int_after("collisions", tx_errors_line) : 0
      end

      def extract_int_after(keyword, line)
        match = line.match(/\b#{Regexp.escape(keyword)}\s+(\d+)/)
        match ? match[1].to_i : 0
      end
    end
  end
end
