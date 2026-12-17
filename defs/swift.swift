// ==== suomi-henkilotunnus
private func validateCompact(_ s: [UInt8]) -> ErrorKind? {
    // Work on bytes so single positions can be matched directly.
    let b = s
    // Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    // sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    // digits (individual number); position 11 a digit or upper-case check character.
    let shape = b.allSatisfy { $0 < 0x80 }
        && b.count == 11
        && isDigits(b[0..<6])
        && (b[6] == UInt8(ascii: "+") || b[6] == UInt8(ascii: "-")
            || (b[6] >= UInt8(ascii: "A") && b[6] <= UInt8(ascii: "F"))
            || (b[6] >= UInt8(ascii: "U") && b[6] <= UInt8(ascii: "Y")))
        && isDigits(b[7..<10])
        && ((b[10] >= UInt8(ascii: "0") && b[10] <= UInt8(ascii: "9")) || (b[10] >= UInt8(ascii: "A") && b[10] <= UInt8(ascii: "Z")))
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as Characters; any other length is Length.
    if !shape {
        return scalarCount(s) == 11 ? .characters : .length
    }
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    let century: Int
    if b[6] == UInt8(ascii: "+") {
        century = 1800
    } else if b[6] >= UInt8(ascii: "A") && b[6] <= UInt8(ascii: "F") {
        century = 2000
    } else {
        century = 1900
    }
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if !isCalendarDate(century + field(s[4..<6]), field(s[2..<4]), field(s[0..<2])) {
        return .date
    }
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    let serial = field(s[7..<10])
    if !(2...899).contains(serial) {
        return .structure
    }
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    let n = number(Array(s[0..<6]) + Array(s[7..<10]))
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    let table = Array("0123456789ABCDEFHJKLMNPRSTUVWXY".utf8)
    // The remainder modulo 31 picks the character (it is always below 31, so the fallback
    // to 0 is never used).
    let index = Int(n % 31)
    // Position 11 must be that character; otherwise Checksum.
    return table[index] == b[10] ? nil : .checksum
}

private func compactUnchecked(_ value: [UInt8]) -> [UInt8] {
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    value.filter { $0 != UInt8(ascii: " ") }
}
// TESTS
func testCoversProseExample() {
    expect("311280-888Y", nil)
}

func testChecksCenturySignsSerialAndLeapYear() {
    expect("131052+308T", nil)
    expect("131052U308T", nil)
    expect("290200A002C", nil)
    expect("290200+002C", .date)
    expect("131052-001B", .structure)
    expect("131052-900T", .structure)
    expect("131052-308A", .checksum)
}
