# ==== suomi-henkilotunnus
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
# TESTS
def test_covers_prose_example
  assert_kind "311280-888Y", nil
end

def test_checks_century_signs_serial_and_leap_year
  assert_kind "131052+308T", nil
  assert_kind "131052U308T", nil
  assert_kind "290200A002C", nil
  assert_kind "290200+002C", :date
  assert_kind "131052-001B", :structure
  assert_kind "131052-900T", :structure
  assert_kind "131052-308A", :checksum
end
