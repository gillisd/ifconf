# frozen_string_literal: true

module Ifconfig
  class InterfaceStatistics
    BYTE_UNITS = ["B", "KiB", "MiB", "GiB", "TiB"].freeze

    attr_reader :rx_packets, :rx_bytes, :rx_errors, :rx_dropped, :rx_overruns, :rx_frame,
                :tx_packets, :tx_bytes, :tx_errors, :tx_dropped, :tx_overruns, :tx_carrier,
                :collisions

    def initialize(rx_packets:, rx_bytes:, rx_errors:, rx_dropped:, rx_overruns:, rx_frame:,
                   tx_packets:, tx_bytes:, tx_errors:, tx_dropped:, tx_overruns:, tx_carrier:,
                   collisions:)
      counters = [rx_packets, rx_bytes, rx_errors, rx_dropped, rx_overruns, rx_frame,
                  tx_packets, tx_bytes, tx_errors, tx_dropped, tx_overruns, tx_carrier,
                  collisions]
      raise Ifconfig::Error, "counters must be >= 0" if counters.any?(&:negative?)

      @rx_packets = rx_packets
      @rx_bytes = rx_bytes
      @rx_errors = rx_errors
      @rx_dropped = rx_dropped
      @rx_overruns = rx_overruns
      @rx_frame = rx_frame
      @tx_packets = tx_packets
      @tx_bytes = tx_bytes
      @tx_errors = tx_errors
      @tx_dropped = tx_dropped
      @tx_overruns = tx_overruns
      @tx_carrier = tx_carrier
      @collisions = collisions
      freeze
    end

    def self.build(rx: {}, tx: {}, collisions: 0)
      new(
        rx_packets: rx.fetch(:packets, 0),
        rx_bytes: rx.fetch(:bytes, 0),
        rx_errors: rx.fetch(:errors, 0),
        rx_dropped: rx.fetch(:dropped, 0),
        rx_overruns: rx.fetch(:overruns, 0),
        rx_frame: rx.fetch(:frame, 0),
        tx_packets: tx.fetch(:packets, 0),
        tx_bytes: tx.fetch(:bytes, 0),
        tx_errors: tx.fetch(:errors, 0),
        tx_dropped: tx.fetch(:dropped, 0),
        tx_overruns: tx.fetch(:overruns, 0),
        tx_carrier: tx.fetch(:carrier, 0),
        collisions: collisions
      )
    end

    def self.zero
      build
    end

    def total_packets
      @rx_packets + @tx_packets
    end

    def total_bytes
      @rx_bytes + @tx_bytes
    end

    def total_errors
      @rx_errors + @tx_errors
    end

    def total_dropped
      @rx_dropped + @tx_dropped
    end

    def error_rate
      return 0.0 if total_packets.zero?

      total_errors.to_f / total_packets
    end

    def drop_rate
      return 0.0 if total_packets.zero?

      total_dropped.to_f / total_packets
    end

    def healthy?
      @rx_errors.zero? && @tx_errors.zero?
    end

    def rx_bytes_human
      humanize_bytes(@rx_bytes)
    end

    def tx_bytes_human
      humanize_bytes(@tx_bytes)
    end

    def to_h
      {
        rx_packets: @rx_packets, rx_bytes: @rx_bytes,
        rx_errors: @rx_errors, rx_dropped: @rx_dropped,
        rx_overruns: @rx_overruns, rx_frame: @rx_frame,
        tx_packets: @tx_packets, tx_bytes: @tx_bytes,
        tx_errors: @tx_errors, tx_dropped: @tx_dropped,
        tx_overruns: @tx_overruns, tx_carrier: @tx_carrier,
        collisions: @collisions
      }
    end

    def ==(other)
      other.is_a?(InterfaceStatistics) && to_h == other.to_h
    end

    alias_method :eql?, :==

    def hash
      to_h.hash
    end

    private

    def humanize_bytes(bytes)
      return "0.0 B" if bytes.zero?

      value = bytes.to_f
      unit = BYTE_UNITS[0]
      BYTE_UNITS.each_with_index do |u, i|
        unit = u
        break if value < 1024 || i == BYTE_UNITS.length - 1

        value /= 1024.0
      end
      # Truncate to 1 decimal place (matching ifconfig output behavior)
      truncated = (value * 10).floor / 10.0
      format("%.1f %s", truncated, unit)
    end
  end
end
