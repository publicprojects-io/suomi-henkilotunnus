// ==== suomi-henkilotunnus
// COMPACT: removes spaces only, because "-" is a century sign
// EXAMPLE: "131052-308T"
/// DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s),
/// a three-digit individual number (002 to 899) and a check character: the nine digits
/// DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are
/// upper case; nothing is re-cased.
fn validate_compact(s: &str) -> Result<(), E> {
    // Work on bytes so single positions can be matched directly.
    let b = s.as_bytes();
    // Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    // sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    // digits (individual number); position 11 a digit or upper-case check character.
    let shape = s.is_ascii()
        && b.len() == 11
        && is_digits(&s[0..6])
        && matches!(b[6], b'+' | b'-' | b'A'..=b'F' | b'U'..=b'Y')
        && is_digits(&s[7..10])
        && (b[10].is_ascii_digit() || b[10].is_ascii_uppercase());
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as Characters; any other length is Length.
    if !shape {
        return Err(if s.chars().count() == 11 { E::Characters } else { E::Length });
    }
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    let century = match b[6] {
        b'+' => 1800,
        b'A'..=b'F' => 2000,
        _ => 1900,
    };
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if !is_calendar_date(century + field(&s[4..6]), field(&s[2..4]), field(&s[0..2])) {
        return Err(E::Date);
    }
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    let serial = field(&s[7..10]);
    if !(2..=899).contains(&serial) {
        return Err(E::Structure);
    }
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    let n = number(&format!("{}{}", &s[0..6], &s[7..10]));
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    let table = b"0123456789ABCDEFHJKLMNPRSTUVWXY";
    // The remainder modulo 31 picks the character (it is always below 31, so the fallback
    // to 0 is never used).
    let index = usize::try_from(n % 31).unwrap_or(0);
    // Position 11 must be that character; otherwise Checksum.
    if table[index] == b[10] { Ok(()) } else { Err(E::Checksum) }
}
fn compact(value: &str) -> String {
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    value.replace(' ', "")
}
// TESTS
#[test]
fn covers_prose_example() {
    assert_eq!(validate("311280-888Y"), Ok(()));
}

#[test]
fn checks_century_signs_serial_and_leap_year() {
    assert_eq!(validate("131052+308T"), Ok(()));
    assert_eq!(validate("131052U308T"), Ok(()));
    assert_eq!(validate("290200A002C"), Ok(()));
    assert_eq!(validate("290200+002C"), Err(E::Date));
    assert_eq!(validate("131052-001B"), Err(E::Structure));
    assert_eq!(validate("131052-900T"), Err(E::Structure));
    assert_eq!(validate("131052-308A"), Err(E::Checksum));
}
