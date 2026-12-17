// ==== suomi-henkilotunnus
private fun validateCompact(s: String): ErrorKind? {
    // Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    // sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    // digits (individual number); position 11 a digit or upper-case check character.
    val shape = isAscii(s) &&
        s.length == 11 &&
        isDigits(s.substring(0, 6)) &&
        isCenturySign(s[6]) &&
        isDigits(s.substring(7, 10)) &&
        (s[10] in '0'..'9' || s[10] in 'A'..'Z')
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as CHARACTERS; any other length is LENGTH.
    if (!shape) {
        return if (s.codePointCount(0, s.length) == 11) ErrorKind.CHARACTERS else ErrorKind.LENGTH
    }
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    val sign = s[6]
    val century = if (sign == '+') 1800 else if (sign in 'A'..'F') 2000 else 1900
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else DATE).
    if (!isCalendarDate(
            century + field(s.substring(4, 6)),
            field(s.substring(2, 4)),
            field(s.substring(0, 2)),
        )
    ) {
        return ErrorKind.DATE
    }
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (STRUCTURE).
    val serial = field(s.substring(7, 10))
    if (serial < 2 || serial > 899) {
        return ErrorKind.STRUCTURE
    }
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    val n = number(s.substring(0, 6) + s.substring(7, 10))
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    val table = "0123456789ABCDEFHJKLMNPRSTUVWXY"
    // The remainder modulo 31 picks the character (it is always below 31).
    val index = (n % 31).toInt()
    // Position 11 must be that character; otherwise CHECKSUM.
    return if (table[index] == s[10]) null else ErrorKind.CHECKSUM
}
/** True when every character of [s] is ASCII (the empty string included). */
private fun isAscii(s: String): Boolean = s.all { it.code <= 0x7f }
/** True for a century sign: +, -, A to F, or U to Y. */
private fun isCenturySign(c: Char): Boolean = c == '+' || c == '-' || c in 'A'..'F' || c in 'U'..'Y'
/** Spaces removed; see [compact]. */
private fun compactUnchecked(value: String): String {
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    return value.replace(" ", "")
}
// TESTS
@Test
fun coversProseExample() {
    expect("311280-888Y", null)
}

@Test
fun checksCenturySignsSerialAndLeapYear() {
    expect("131052+308T", null)
    expect("131052U308T", null)
    expect("290200A002C", null)
    expect("290200+002C", ErrorKind.DATE)
    expect("131052-001B", ErrorKind.STRUCTURE)
    expect("131052-900T", ErrorKind.STRUCTURE)
    expect("131052-308A", ErrorKind.CHECKSUM)
}
