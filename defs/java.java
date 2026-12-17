// ==== suomi-henkilotunnus
private static ErrorKind validateCompact(String s) {
    // Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    // sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    // digits (individual number); position 11 a digit or upper-case check character.
    boolean shape = isAscii(s)
        && s.length() == 11
        && isDigits(s.substring(0, 6))
        && isCenturySign(s.charAt(6))
        && isDigits(s.substring(7, 10))
        && ((s.charAt(10) >= '0' && s.charAt(10) <= '9') || (s.charAt(10) >= 'A' && s.charAt(10) <= 'Z'));
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as CHARACTERS; any other length is LENGTH.
    if (!shape) {
        return s.codePointCount(0, s.length()) == 11 ? ErrorKind.CHARACTERS : ErrorKind.LENGTH;
    }
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    char sign = s.charAt(6);
    int century = sign == '+' ? 1800 : (sign >= 'A' && sign <= 'F') ? 2000 : 1900;
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else DATE).
    if (!isCalendarDate(century + field(s.substring(4, 6)), field(s.substring(2, 4)),
            field(s.substring(0, 2)))) {
        return ErrorKind.DATE;
    }
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (STRUCTURE).
    int serial = field(s.substring(7, 10));
    if (serial < 2 || serial > 899) {
        return ErrorKind.STRUCTURE;
    }
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    long n = number(s.substring(0, 6) + s.substring(7, 10));
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    String table = "0123456789ABCDEFHJKLMNPRSTUVWXY";
    // The remainder modulo 31 picks the character (it is always below 31).
    int index = (int) (n % 31);
    // Position 11 must be that character; otherwise CHECKSUM.
    return table.charAt(index) == s.charAt(10) ? null : ErrorKind.CHECKSUM;
}
/** True when every character of {@code s} is ASCII (the empty string included). */
private static boolean isAscii(String s) {
    for (int i = 0; i < s.length(); i++) {
        if (s.charAt(i) > 0x7f) {
            return false;
        }
    }
    return true;
}
/** True for a century sign: +, -, A to F, or U to Y. */
private static boolean isCenturySign(char c) {
    return c == '+' || c == '-' || (c >= 'A' && c <= 'F') || (c >= 'U' && c <= 'Y');
}
/** Spaces removed; see {@link #compact(String)}. */
private static String compactUnchecked(String value) {
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    return value.replace(" ", "");
}
// TESTS
@Test
void coversProseExample() {
    expect("311280-888Y", null);
}

@Test
void checksCenturySignsSerialAndLeapYear() {
    expect("131052+308T", null);
    expect("131052U308T", null);
    expect("290200A002C", null);
    expect("290200+002C", ErrorKind.DATE);
    expect("131052-001B", ErrorKind.STRUCTURE);
    expect("131052-900T", ErrorKind.STRUCTURE);
    expect("131052-308A", ErrorKind.CHECKSUM);
}
