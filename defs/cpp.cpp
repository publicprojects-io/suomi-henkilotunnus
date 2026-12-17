// ==== suomi-henkilotunnus
inline std::optional<error_kind> validate_compact(std::string_view s) {
    // Work on bytes so single positions can be matched directly.
    bool ascii = true;
    for (char c : s) {
        if (static_cast<unsigned char>(c) >= 0x80) {
            ascii = false;
        }
    }
    // Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    // sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    // digits (individual number); position 11 a digit or upper-case check character.
    const bool shape = ascii && s.size() == 11 && is_digits(s.substr(0, 6)) &&
                       (s[6] == '+' || s[6] == '-' || (s[6] >= 'A' && s[6] <= 'F') ||
                        (s[6] >= 'U' && s[6] <= 'Y')) &&
                       is_digits(s.substr(7, 3)) && (is_ascii_digit(s[10]) || is_ascii_upper(s[10]));
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as Characters; any other length is Length.
    if (!shape) {
        return char_count(s) == 11 ? error_kind::characters : error_kind::length;
    }
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    long long century = 1900;
    if (s[6] == '+') {
        century = 1800;
    } else if (s[6] >= 'A' && s[6] <= 'F') {
        century = 2000;
    }
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if (!is_calendar_date(century + field(s.substr(4, 2)), field(s.substr(2, 2)), field(s.substr(0, 2)))) {
        return error_kind::date;
    }
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    const long long serial = field(s.substr(7, 3));
    if (serial < 2 || serial > 899) {
        return error_kind::structure;
    }
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    std::string nine(s.substr(0, 6));
    nine += s.substr(7, 3);
    const long long n = number(nine);
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    static constexpr std::string_view table = "0123456789ABCDEFHJKLMNPRSTUVWXY";
    // The remainder modulo 31 picks the character (it is always below 31).
    // Position 11 must be that character; otherwise Checksum.
    if (table[static_cast<std::size_t>(n % 31)] == s[10]) {
        return std::nullopt;
    }
    return error_kind::checksum;
}
inline std::string compact_unchecked(std::string_view value) {
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    std::string out;
    out.reserve(value.size());
    for (char c : value) {
        if (c != ' ') {
            out.push_back(c);
        }
    }
    return out;
}
// TESTS
void test_covers_prose_example() {
    expect("311280-888Y", std::nullopt);
}

void test_checks_century_signs_serial_and_leap_year() {
    expect("131052+308T", std::nullopt);
    expect("131052U308T", std::nullopt);
    expect("290200A002C", std::nullopt);
    expect("290200+002C", error_kind::date);
    expect("131052-001B", error_kind::structure);
    expect("131052-900T", error_kind::structure);
    expect("131052-308A", error_kind::checksum);
}
