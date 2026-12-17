# ==== suomi-henkilotunnus
def _validate_compact(s: str) -> ErrorKind | None:
    # Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    # sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    # digits (individual number); position 11 a digit or upper-case check character. The
    # ASCII test comes first, so after it len(s) is the byte length and s[i] a single byte.
    shape = (
        s.isascii()
        and len(s) == 11
        and _is_digits(s[0:6])
        and (s[6] in "+-" or "A" <= s[6] <= "F" or "U" <= s[6] <= "Y")
        and _is_digits(s[7:10])
        and ("0" <= s[10] <= "9" or "A" <= s[10] <= "Z")
    )
    # A string of the right length (in characters) has a wrong character somewhere, so it is
    # reported as Characters; any other length is Length.
    if not shape:
        return ErrorKind.CHARACTERS if len(s) == 11 else ErrorKind.LENGTH
    # The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    if s[6] == "+":
        century = 1800
    elif "A" <= s[6] <= "F":
        century = 2000
    else:
        century = 1900
    # Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if not _is_calendar_date(century + _field(s[4:6]), _field(s[2:4]), _field(s[0:2])):
        return ErrorKind.DATE
    # Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    # even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    serial = _field(s[7:10])
    if not 2 <= serial <= 899:
        return ErrorKind.STRUCTURE
    # The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    # sign left out.
    n = _number(s[0:6] + s[7:10])
    # The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    # are left out because they are easily confused with other characters.
    table = "0123456789ABCDEFHJKLMNPRSTUVWXY"
    # The remainder modulo 31 picks the character (it is always below 31).
    # Position 11 must be that character; otherwise Checksum.
    return None if table[n % 31] == s[10] else ErrorKind.CHECKSUM


def _compact_unchecked(value: str) -> str:
    # Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    return value.replace(" ", "")
# TESTS
def test_covers_prose_example() -> None:
    expect("311280-888Y", None)


def test_checks_century_signs_serial_and_leap_year() -> None:
    expect("131052+308T", None)
    expect("131052U308T", None)
    expect("290200A002C", None)
    expect("290200+002C", ErrorKind.DATE)
    expect("131052-001B", ErrorKind.STRUCTURE)
    expect("131052-900T", ErrorKind.STRUCTURE)
    expect("131052-308A", ErrorKind.CHECKSUM)
