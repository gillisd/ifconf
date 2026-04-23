module Ifconf
  # Records a non-fatal parsing problem with its raw fragment, reason, line number, and severity.
  class ParseError
    include PatternMatchable

    SEVERITIES = Set[:warning, :error].freeze

    attr_reader :raw_fragment, :reason, :line_number, :severity

    def self.build(raw:, reason:, line:, severity: :error)
      new(raw_fragment: raw, reason: reason, line_number: line, severity: severity)
    end

    def initialize(raw_fragment:, reason:, line_number:, severity:)
      raise Ifconf::Error, "line_number must be >= 0" if line_number.negative?
      raise Ifconf::Error, "severity must be :warning or :error" unless SEVERITIES.include?(severity)
      raise Ifconf::Error, "reason must not be empty" if reason.nil? || reason.empty?

      @raw_fragment = raw_fragment
      @reason = reason
      @line_number = line_number
      @severity = severity
      freeze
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

    alias to_s message

    def to_h
      {
        raw_fragment: @raw_fragment,
        reason: @reason,
        line_number: @line_number,
        severity: @severity,
      }
    end

    def ==(other)
      other.is_a?(ParseError) && to_h == other.to_h
    end

    alias eql? ==

    def hash
      to_h.hash
    end
  end
end
