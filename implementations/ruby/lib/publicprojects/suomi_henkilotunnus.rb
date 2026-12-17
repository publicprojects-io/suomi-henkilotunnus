# frozen_string_literal: true

require_relative "suomi_henkilotunnus/version"

# The Public Projects family of national-identifier validators. Each gem of the family defines
# one module inside this namespace, so any number of them can be loaded together.
module PublicProjects
  # Validate the Personal Identity Code (HETU) of Finland (Henkilötunnus (HETU)).
  #
  # Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+
  # for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males
  # and even for females; for people born in Finland the range is 002–899), and Q is the check
  # character (a digit or letter from a defined alphabet). Example: 311280-888Y.
  #
  # DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
  # three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
  # number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing
  # is re-cased.
  #
  # The rules are tried in order and the first one broken is reported:
  #
  # - +:characters+: a character outside the identifier's alphabet, such as a letter where only
  #   digits belong, a lower-case letter, or a symbol.
  # - +:length+: too few or too many characters once separators are removed.
  # - +:date+: the embedded date of birth is not a real calendar date.
  # - +:structure+: a rule of the scheme is broken, such as an unassigned prefix, a reserved
  #   block, a region code that does not exist, or a serial that is never issued.
  # - +:checksum+: the check digit or check letter does not match the rest of the number, which
  #   usually means a typing mistake.
  #
  # Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
  # that passes is well formed; it does not prove that the identifier was issued.
  #
  # Input is read as UTF-8. A String in another encoding is converted first, and bytes that are
  # not valid in their encoding never raise: they are read as U+FFFD, which no scheme accepts.
  #
  # @example
  #   require "publicprojects/suomi_henkilotunnus"
  #
  #   PublicProjects::SuomiHenkilotunnus.validate("131052-308T") # => nil
  #   number = PublicProjects::SuomiHenkilotunnus::Identifier.parse("131052-308T")
  #   number.value # => "131052-308T"
  #
  # This gem is the Ruby twin of the Rust crate suomi-henkilotunnus: same rules, same error kinds,
  # same worked examples. The contract is in spec/index.md.
  module SuomiHenkilotunnus
    # The error kinds, in the order of the Rust crate's +Error+ variants. They are the same in
    # every gem of this family; a kind carries no part of the rejected input, so it is safe to
    # log.
    #
    # - +:characters+: Characters that cannot appear in this identifier. For this identifier: a
    #   character outside the identifier's alphabet, such as a letter where only digits belong, a
    #   lower-case letter, or a symbol.
    # - +:length+: The wrong number of characters. For this identifier: too few or too many
    #   characters once separators are removed.
    # - +:checksum+: The check digit or check letter does not match. For this identifier: the
    #   check digit or check letter does not match the rest of the number, which usually means a
    #   typing mistake.
    # - +:date+: An embedded date of birth that is not a real calendar date. For this identifier:
    #   the embedded date of birth is not a real calendar date.
    # - +:structure+: Another structural rule of the scheme (an unassigned prefix, a reserved
    #   block, an impossible serial). For this identifier: a rule of the scheme is broken, such as
    #   an unassigned prefix, a reserved block, a region code that does not exist, or a serial that
    #   is never issued.
    KINDS = %i[characters length checksum date structure].freeze

    # A short lower-case description of each error kind, the same text as the Rust crate's
    # +Display+. It never contains any part of the input.
    DESCRIPTIONS = {
      characters: "characters that cannot appear in this identifier",
      length: "the wrong number of characters",
      checksum: "the check digit or check letter does not match",
      date: "an embedded date that is not a real calendar date",
      structure: "a structural rule of the scheme is broken"
    }.freeze
    private_constant :DESCRIPTIONS

    # Raised by Identifier.parse for a value that SuomiHenkilotunnus.validate rejects.
    #
    # Its {#kind} names the rule broken and its message is that kind's description (see
    # {SuomiHenkilotunnus.describe}); neither contains any part of the input, so it is safe to log.
    class Error < ArgumentError
      # @return [Symbol] the rule the value broke, one of {KINDS}.
      attr_reader :kind

      # @param kind [Symbol] one of {KINDS}.
      # @raise [ArgumentError] if +kind+ is not one of {KINDS}.
      def initialize(kind)
        @kind = kind
        super(SuomiHenkilotunnus.describe(kind))
      end
    end

    # A Personal Identity Code (HETU) (Finland) that has passed SuomiHenkilotunnus.validate, held in
    # its compact form.
    #
    # DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
    # three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as
    # a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case;
    # nothing is re-cased.
    #
    # Constructing one validates first (+new+ and {.parse} raise {Error}; {.try_parse} returns
    # nil), so holding one proves the value is well formed. Instances are frozen. Equality,
    # hashing and ordering use the compact form, so two spellings of the same identifier are
    # equal.
    class Identifier
      include Comparable

      # @return [String] the identifier in its compact form.
      attr_reader :value

      # Validate the identifier and keep its compact form.
      #
      # @param value [String]
      # @return [Identifier]
      # @raise [Error] naming the first rule broken.
      # @raise [TypeError] if +value+ is not a String.
      def self.parse(value)
        new(value)
      end

      # Like {.parse}, but return nil instead of raising for an invalid value.
      #
      # @param value [String]
      # @return [Identifier, nil]
      # @raise [TypeError] if +value+ is not a String.
      def self.try_parse(value)
        SuomiHenkilotunnus.valid?(value) ? new(value) : nil
      end

      # Validate +value+ and keep its compact form.
      #
      # @param value [String]
      # @raise [Error] naming the first rule broken.
      # @raise [TypeError] if +value+ is not a String.
      def initialize(value)
        kind = SuomiHenkilotunnus.validate(value)
        raise Error, kind if kind

        @value = SuomiHenkilotunnus.compact(value).freeze
        freeze
      end

      # @return [String] the compact form, without separators.
      def to_s
        @value
      end

      # @return [String]
      def inspect
        "#<#{self.class.name} #{@value.inspect}>"
      end

      # Orders by the compact form.
      #
      # @param other [Object]
      # @return [Integer, nil] nil when +other+ is not an Identifier.
      def <=>(other)
        other.is_a?(Identifier) ? @value <=> other.value : nil
      end

      # True when both hold the same compact form.
      #
      # @param other [Object]
      # @return [Boolean]
      def ==(other)
        other.is_a?(Identifier) && @value == other.value
      end
      alias eql? ==

      # @return [Integer] a hash of the compact form.
      def hash
        [Identifier, @value].hash
      end
    end

    class << self
      # Validate a Personal Identity Code (HETU) (Finland). The value is first reduced to its
      # compact form; the rules then run in order and the first one broken is returned.
      #
      # A passing value is well formed; it is not proof that the identifier was issued.
      #
      # @param value [String]
      # @return [Symbol, nil] nil when every rule passes, otherwise the first rule broken, one of
      #   {KINDS}.
      # @raise [TypeError] if +value+ is not a String.
      def validate(value)
        # Separators are removed first, then the identifier's own rules run on what remains.
        validate_compact(compact_unchecked(utf8(value)))
      end

      # True when {.validate} accepts the identifier.
      #
      # @param value [String]
      # @return [Boolean]
      # @raise [TypeError] if +value+ is not a String.
      def valid?(value)
        validate(value).nil?
      end

      # The identifier as the validator reads it: separators removed (removes spaces only, because
      # "-" is a century sign); nothing else is touched.
      #
      # .validate calls this first, and Identifier stores its result. It never fails on a String:
      # validation, not normalization, decides whether a value is acceptable. Applying it twice
      # gives the same result as applying it once. The result is a UTF-8 String.
      #
      # @param value [String]
      # @return [String]
      # @raise [TypeError] if +value+ is not a String.
      def compact(value)
        compact_unchecked(utf8(value)).dup
      end

      # A short lower-case description of an error kind, the same text as the Rust crate's
      # +Display+. It never contains any part of the input.
      #
      # @param kind [Symbol] one of {KINDS}.
      # @return [String]
      # @raise [ArgumentError] if +kind+ is not one of {KINDS}.
      def describe(kind)
        DESCRIPTIONS.fetch(kind) { raise ArgumentError, "unknown error kind" }
      end

      private

      # The value as a valid UTF-8 String. A String in another encoding is converted; bytes that
      # are not valid in their encoding become U+FFFD. Raises TypeError, without echoing the
      # value, for anything that is not a String.
      #
      # @param value [String]
      # @return [String]
      def utf8(value)
        raise TypeError, "expected String, got #{value.class}" unless value.is_a?(String)

        s =
          if value.encoding == Encoding::UTF_8
            value
          elsif value.encoding == Encoding::BINARY || value.encoding == Encoding::US_ASCII
            value.dup.force_encoding(Encoding::UTF_8)
          else
            begin
              value.encode(Encoding::UTF_8, invalid: :replace, undef: :replace)
            rescue EncodingError
              value.dup.force_encoding(Encoding::UTF_8)
            end
          end
        s.valid_encoding? ? s : s.scrub
      end

      # -----------------------------------------------------------------------------------------
      # The validator. It receives the compact form and applies the scheme's rules in order,
      # returning the first rule broken, or nil when every rule passes. It returns exactly what
      # the Rust crate's validator returns for the same input.

      def validate_compact(s)
        # Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
        # sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
        # digits (individual number); position 11 a digit or upper-case check character. The
        # ASCII test comes first, so after it s.length is the byte length and s[i] a single byte.
        shape = s.ascii_only? &&
                s.length == 11 &&
                is_digits(s[0...6]) &&
                s[6].match?(/\A[-+A-FU-Y]\z/) &&
                is_digits(s[7...10]) &&
                s[10].match?(/\A[0-9A-Z]\z/)
        # A string of the right length (in characters) has a wrong character somewhere, so it is
        # reported as Characters; any other length is Length.
        return s.length == 11 ? :characters : :length unless shape

        # The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
        century =
          if s[6] == "+"
            1800
          elsif s[6] >= "A" && s[6] <= "F"
            2000
          else
            1900
          end
        # Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
        return :date unless is_calendar_date(century + field(s[4...6]), field(s[2...4]),
                                             field(s[0...2]))

        # Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
        # even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
        serial = field(s[7...10])
        return :structure unless (2..899).cover?(serial)

        # The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
        # sign left out.
        n = number(s[0...6] + s[7...10])
        # The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
        # are left out because they are easily confused with other characters.
        table = "0123456789ABCDEFHJKLMNPRSTUVWXY"
        # The remainder modulo 31 picks the character (it is always below 31).
        # Position 11 must be that character; otherwise Checksum.
        table[n % 31] == s[10] ? nil : :checksum
      end

      def compact_unchecked(value)
        # Only spaces are removed: "-" and "+" are century signs and must stay in the value.
        value.delete(" ")
      end

      # -----------------------------------------------------------------------------------------
      # Private helpers. Each identifier gem carries its own copy of the helpers it uses, so the
      # gems share no code and have no dependencies.

      # True when +s+ is non-empty and every character is an ASCII digit.
      #
      # @param s [String]
      # @return [Boolean]
      def is_digits(s)
        s.match?(/\A[0-9]+\z/)
      end

      # The decimal value of an all-digit string; a value too large for a Rust u64 saturates, as the
      # Rust twin's does.
      #
      # @param s [String]
      # @return [Integer]
      def number(s)
        s.each_char.reduce(0) { |n, c| [(n * 10) + (c.ord - 48), 18_446_744_073_709_551_615].min }
      end

      # The decimal value of a short all-digit field (a day, a month, a year); saturates at the
      # largest Rust u32, as the Rust twin's does.
      #
      # @param s [String]
      # @return [Integer]
      def field(s)
        [number(s), 4_294_967_295].min
      end

      # True when year, month (1 to 12) and day name a real calendar day; the year is a full year.
      #
      # @param year [Integer]
      # @param month [Integer]
      # @param day [Integer]
      # @return [Boolean]
      def is_calendar_date(year, month, day)
        leap = ((year % 4).zero? && !(year % 100).zero?) || (year % 400).zero?
        last =
          case month
          when 1, 3, 5, 7, 8, 10, 12 then 31
          when 4, 6, 9, 11 then 30
          when 2 then leap ? 29 : 28
          else return false
          end
        day >= 1 && day <= last
      end
    end
  end
end
