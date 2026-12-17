// ==== suomi-henkilotunnus
/// The longest compact form a valid value can have.
const max_compact_length: usize = 11;

fn validateCompact(s: []const u8) ?ErrorKind {
    // Work on bytes so single positions can be matched directly.
    // Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    // sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    // digits (individual number); position 11 a digit or upper-case check character.
    const shape = isAscii(s) and
        s.len == 11 and
        isDigits(s[0..6]) and
        (s[6] == '+' or s[6] == '-' or (s[6] >= 'A' and s[6] <= 'F') or (s[6] >= 'U' and s[6] <= 'Y')) and
        isDigits(s[7..10]) and
        (isAsciiDigit(s[10]) or isAsciiUpper(s[10]));
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as Characters; any other length is Length.
    if (!shape) return if (charCount(s) == 11) .characters else .length;
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    const century: i64 = switch (s[6]) {
        '+' => 1800,
        'A'...'F' => 2000,
        else => 1900,
    };
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if (!isCalendarDate(century + field(s[4..6]), field(s[2..4]), field(s[0..2]))) return .date;
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    const serial = field(s[7..10]);
    if (!(serial >= 2 and serial <= 899)) return .structure;
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    var nine: [9]u8 = undefined;
    @memcpy(nine[0..6], s[0..6]);
    @memcpy(nine[6..9], s[7..10]);
    const n = number(&nine);
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    const table = "0123456789ABCDEFHJKLMNPRSTUVWXY";
    // The remainder modulo 31 picks the character (it is always below 31, so the
    // conversion to an index always fits).
    const index: usize = @intCast(@mod(n, 31));
    // Position 11 must be that character; otherwise Checksum.
    if (table[index] == s[10]) return null;
    return .checksum;
}

fn compactUnchecked(value: []const u8, out: []u8) []u8 {
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    var n: usize = 0;
    for (value) |c| {
        if (c != ' ') {
            out[n] = c;
            n += 1;
        }
    }
    return out[0..n];
}
// TESTS
test "covers_prose_example" {
    try expect("311280-888Y", null);
}

test "checks_century_signs_serial_and_leap_year" {
    try expect("131052+308T", null);
    try expect("131052U308T", null);
    try expect("290200A002C", null);
    try expect("290200+002C", .date);
    try expect("131052-001B", .structure);
    try expect("131052-900T", .structure);
    try expect("131052-308A", .checksum);
}
