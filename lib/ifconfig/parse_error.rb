# frozen_string_literal: true

require "set"

module Ifconfig
  class ParseError
    SEVERITIES = Set[:warning, :error].freeze

    attr_reader :raw_fragment, :reason, :line_number, :severity

    def initialize(raw_fragment:, reason:, line_number:, severity:)
      raise Ifconfig::Error, "line_number must be >= 0" if line_number < 0
      raise Ifconfig::Error, "severity must be :warning or :error" unless SEVERITIES.include?(severity)
      raise Ifconfig::Error, "reason must not be empty" if reason.nil? || reason.empty?

      @raw_fragment = raw_fragment
      @reason = reason
      @line_number = line_number
      @severity = severity
      freeze
    end

    def self.build(raw:, reason:, line:, severity: :error)
      new(raw_fragment: raw, reason: reason, line_number: line, severity: severity)
    end

    def error?
      @severity == :error
    end

    def warning?
      @severity == :warning
    end

    def message
      "line #{@line_number}: #{@reason}"
    end

    alias_method :to_s, :message

    def to_h
      {
        raw_fragment: @raw_fragment,
        reason: @reason,
        line_number: @line_number,
        severity: @severity
      }
    end

    def ==(other)
      other.is_a?(ParseError) && to_h == other.to_h
    end

    alias_method :eql?, :==

    def hash
      to_h.hash
    end
  end
end
