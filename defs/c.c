// ==== suomi-henkilotunnus
static E validate_compact(const char *s, size_t n) {
    // Work on bytes so single positions can be matched directly.
    // Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    // sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    // digits (individual number); position 11 a digit or upper-case check character.
    bool shape = is_ascii(s, n)
        && n == 11
        && is_digits(s, 6)
        && (s[6] == '+' || s[6] == '-' || (s[6] >= 'A' && s[6] <= 'F') || (s[6] >= 'U' && s[6] <= 'Y'))
        && is_digits(s + 7, 3)
        && (is_digit(s[10]) || is_upper_letter(s[10]));
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as Characters; any other length is Length.
    if (!shape) {
        return char_count(s, n) == 11 ? E_CHARACTERS : E_LENGTH;
    }
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    uint32_t century;
    if (s[6] == '+') {
        century = 1800;
    } else if (s[6] >= 'A' && s[6] <= 'F') {
        century = 2000;
    } else {
        century = 1900;
    }
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if (!is_calendar_date(century + field(s + 4, 2), field(s + 2, 2), field(s, 2))) {
        return E_DATE;
    }
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    uint32_t serial = field(s + 7, 3);
    if (!(serial >= 2 && serial <= 899)) {
        return E_STRUCTURE;
    }
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    char nine[9];
    memcpy(nine, s, 6);
    memcpy(nine + 6, s + 7, 3);
    uint64_t value = number(nine, 9);
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    static const char table[] = "0123456789ABCDEFHJKLMNPRSTUVWXY";
    // The remainder modulo 31 picks the character (it is always below 31, so the fallback
    // to 0 is never used).
    size_t index = (size_t)(value % 31);
    // Position 11 must be that character; otherwise Checksum.
    return table[index] == s[10] ? E_OK : E_CHECKSUM;
}
static size_t compact_unchecked(const char *value, size_t length, char *out, size_t out_size) {
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    size_t len = 0;
    for (size_t i = 0; i < length; i++) {
        if (value[i] != ' ') {
            emit(out, out_size, len++, value[i]);
        }
    }
    return len;
}
// TESTS
static void test_covers_prose_example(void) {
    expect("311280-888Y", E_OK);
}

static void test_checks_century_signs_serial_and_leap_year(void) {
    expect("131052+308T", E_OK);
    expect("131052U308T", E_OK);
    expect("290200A002C", E_OK);
    expect("290200+002C", E_DATE);
    expect("131052-001B", E_STRUCTURE);
    expect("131052-900T", E_STRUCTURE);
    expect("131052-308A", E_CHECKSUM);
}
