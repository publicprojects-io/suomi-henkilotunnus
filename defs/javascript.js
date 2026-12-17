// ==== suomi-henkilotunnus
function validateCompact(s) {
    // Work on character codes so single positions can be matched directly.
    /** @type {(i: number) => number} */
    const b = (i) => s.charCodeAt(i);
    /** @type {(c: number) => boolean} */
    const isDigitCode = (c) => c >= 48 && c <= 57;
    /** @type {(c: number) => boolean} */
    const isUpperCode = (c) => c >= 65 && c <= 90;
    // Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    // sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    // digits (individual number); position 11 a digit or upper-case check character.
    const shape =
        /^[\x00-\x7f]*$/.test(s) &&
        s.length === 11 &&
        isDigits(s.slice(0, 6)) &&
        /^[+\-A-FU-Y]$/.test(s.charAt(6)) &&
        isDigits(s.slice(7, 10)) &&
        (isDigitCode(b(10)) || isUpperCode(b(10)));
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as Characters; any other length is Length.
    if (!shape) return [...s].length === 11 ? "Characters" : "Length";
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    const sign = s.charAt(6);
    const century = sign === "+" ? 1800 : sign >= "A" && sign <= "F" ? 2000 : 1900;
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if (!isCalendarDate(century + field(s.slice(4, 6)), field(s.slice(2, 4)), field(s.slice(0, 2)))) {
        return "Date";
    }
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    const serial = field(s.slice(7, 10));
    if (serial < 2 || serial > 899) return "Structure";
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    const n = number(s.slice(0, 6) + s.slice(7, 10));
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    const table = "0123456789ABCDEFHJKLMNPRSTUVWXY";
    // The remainder modulo 31 picks the character (it is always below 31).
    const index = n % 31;
    // Position 11 must be that character; otherwise Checksum.
    return table.charAt(index) === s.charAt(10) ? null : "Checksum";
}
function compact(value) {
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    return value.replaceAll(" ", "");
}
// TESTS
test("covers prose example", () => {
    assert.deepEqual(validate("311280-888Y"), { valid: true });
});

test("checks century signs serial and leap year", () => {
    assert.deepEqual(validate("131052+308T"), { valid: true });
    assert.deepEqual(validate("131052U308T"), { valid: true });
    assert.deepEqual(validate("290200A002C"), { valid: true });
    assert.deepEqual(validate("290200+002C"), { valid: false, error: "Date" });
    assert.deepEqual(validate("131052-001B"), { valid: false, error: "Structure" });
    assert.deepEqual(validate("131052-900T"), { valid: false, error: "Structure" });
    assert.deepEqual(validate("131052-308A"), { valid: false, error: "Checksum" });
});
