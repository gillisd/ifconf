module Ifconf
  module Parsers
    # Pure-function utilities for converting between dotted-decimal, hex, and CIDR prefix subnet masks.
    module MaskConverter
      module_function

      def to_prefix(mask)
        mask.start_with?("0x") ? hex_to_prefix(mask) : dotted_to_prefix(mask)
      end

      def dotted_to_prefix(mask)
        octets = mask.split(".").map(&:to_i)
        bits = octets.map { |o| o.to_s(2).rjust(8, "0") }.join
        bits.count("1")
      end

      def prefix_to_dotted(prefix)
        bits = ("1" * prefix).ljust(32, "0")
        bits.scan(/.{8}/).map { |b| b.to_i(2) }.join(".")
      end

      def hex_to_prefix(hex)
        int_val = Integer(hex)
        int_val.to_s(2).count("1")
      end

      def hex_to_dotted(hex)
        prefix_to_dotted(hex_to_prefix(hex))
      end

      def prefix_to_hex(prefix)
        mask_int = prefix.zero? ? 0 : ((0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF)
        format("0x%08x", mask_int)
      end

      def wildcard(prefix)
        mask_int = prefix.zero? ? 0 : ((0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF)
        wildcard_int = mask_int ^ 0xFFFFFFFF
        [(wildcard_int >> 24) & 0xFF,
         (wildcard_int >> 16) & 0xFF,
         (wildcard_int >> 8) & 0xFF,
         wildcard_int & 0xFF].join(".")
      end

      def valid_mask?(mask)
        octets = mask.split(".")
        return false unless octets.length == 4

        int_vals = octets.map(&:to_i)
        return false if int_vals.any? { |o| o.negative? || o > 255 }

        bits = int_vals.map { |o| o.to_s(2).rjust(8, "0") }.join
        # Must be contiguous 1s followed by 0s
        bits.match?(/\A1*0*\z/)
      end
    end
  end
end
