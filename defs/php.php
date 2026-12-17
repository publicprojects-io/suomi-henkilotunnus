// ==== suomi-henkilotunnus
private static function validateCompact(string $s): ?ErrorKind
{
    // Work on bytes so single positions can be matched directly.
    $n = strlen($s);
    $ascii = true;
    for ($i = 0; $i < $n; $i++) {
        if (ord($s[$i]) >= 0x80) {
            $ascii = false;
        }
    }
    // Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    // sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    // digits (individual number); position 11 a digit or upper-case check character.
    $sign = $n > 6 ? ord($s[6]) : 0;
    $shape = $ascii
        && $n === 11
        && self::isDigits(substr($s, 0, 6))
        && ($sign === 0x2B || $sign === 0x2D
            || ($sign >= 0x41 && $sign <= 0x46) || ($sign >= 0x55 && $sign <= 0x59))
        && self::isDigits(substr($s, 7, 3))
        && self::isUpperAlnum($s[10]);
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as Characters; any other length is Length.
    if (!$shape) {
        return self::charCount($s) === 11 ? ErrorKind::Characters : ErrorKind::Length;
    }
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    $century = 1900;
    if ($sign === 0x2B) {
        $century = 1800;
    } elseif ($sign >= 0x41 && $sign <= 0x46) {
        $century = 2000;
    }
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if (
        !self::isCalendarDate(
            $century + self::field(substr($s, 4, 2)),
            self::field(substr($s, 2, 2)),
            self::field(substr($s, 0, 2)),
        )
    ) {
        return ErrorKind::Date;
    }
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    $serial = self::field(substr($s, 7, 3));
    if ($serial < 2 || $serial > 899) {
        return ErrorKind::Structure;
    }
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    $number = self::number(substr($s, 0, 6) . substr($s, 7, 3));
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    $table = '0123456789ABCDEFHJKLMNPRSTUVWXY';
    // The remainder modulo 31 picks the character (it is always below 31, so the fallback
    // to 0 is never used).
    $index = $number % 31;
    // Position 11 must be that character; otherwise Checksum.
    return $table[$index] === $s[10] ? null : ErrorKind::Checksum;
}
private static function compactUnchecked(string $value): string
{
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    return str_replace(' ', '', $value);
}
// TESTS
public function testCoversProseExample(): void
{
    $this->expect('311280-888Y', null);
}

public function testChecksCenturySignsSerialAndLeapYear(): void
{
    $this->expect('131052+308T', null);
    $this->expect('131052U308T', null);
    $this->expect('290200A002C', null);
    $this->expect('290200+002C', ErrorKind::Date);
    $this->expect('131052-001B', ErrorKind::Structure);
    $this->expect('131052-900T', ErrorKind::Structure);
    $this->expect('131052-308A', ErrorKind::Checksum);
}
