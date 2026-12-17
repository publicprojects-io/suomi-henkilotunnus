// ==== suomi-henkilotunnus
private static E? ValidateCompact(string s)
{
    // Work on characters so single positions can be matched directly. Expected shape: eleven
    // ASCII characters; positions 1-6 digits (DDMMYY); position 7 a century sign (+, -, A-F,
    // or U-Y, the extra 1900s signs introduced in 2023); positions 8-10 digits (individual
    // number); position 11 a digit or upper-case check character.
    var ascii = true;
    foreach (var c in s)
    {
        if (c > '\u007f')
        {
            ascii = false;
        }
    }
    var shape = ascii
        && s.Length == 11
        && IsDigits(s[0..6])
        && s[6] is '+' or '-' or (>= 'A' and <= 'F') or (>= 'U' and <= 'Y')
        && IsDigits(s[7..10])
        && s[10] is (>= '0' and <= '9') or (>= 'A' and <= 'Z');
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as Characters; any other length is Length.
    if (!shape)
    {
        return ScalarCount(s) == 11 ? E.Characters : E.Length;
    }
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    var century = s[6] switch
    {
        '+' => 1800,
        >= 'A' and <= 'F' => 2000,
        _ => 1900,
    };
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if (!IsCalendarDate(century + Field(s[4..6]), Field(s[2..4]), Field(s[0..2])))
    {
        return E.Date;
    }
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    var serial = Field(s[7..10]);
    if (serial is < 2 or > 899)
    {
        return E.Structure;
    }
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    var n = Number(string.Concat(s[0..6], s[7..10]));
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    const string table = "0123456789ABCDEFHJKLMNPRSTUVWXY";
    // The remainder modulo 31 picks the character (it is always below 31).
    var index = (int)(n % 31);
    // Position 11 must be that character; otherwise Checksum.
    return table[index] == s[10] ? null : E.Checksum;
}
/// <summary>The number of Unicode scalar values in <paramref name="s"/> (a surrogate pair counts once).</summary>
private static int ScalarCount(string s)
{
    var n = 0;
    for (var i = 0; i < s.Length; i++)
    {
        if (char.IsSurrogatePair(s, i))
        {
            i++;
        }
        n++;
    }
    return n;
}
/// <summary>Spaces removed; see <see cref="Compact"/>.</summary>
private static string CompactUnchecked(string value)
{
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    return value.Replace(" ", string.Empty, StringComparison.Ordinal);
}
// TESTS
/// <summary>Covers prose example.</summary>
[Fact]
public void CoversProseExample()
{
    Assert.Null(Id.Validate("311280-888Y"));
}

/// <summary>Checks century signs serial and leap year.</summary>
[Fact]
public void ChecksCenturySignsSerialAndLeapYear()
{
    Assert.Null(Id.Validate("131052+308T"));
    Assert.Null(Id.Validate("131052U308T"));
    Assert.Null(Id.Validate("290200A002C"));
    Assert.Equal(E.Date, Id.Validate("290200+002C"));
    Assert.Equal(E.Structure, Id.Validate("131052-001B"));
    Assert.Equal(E.Structure, Id.Validate("131052-900T"));
    Assert.Equal(E.Checksum, Id.Validate("131052-308A"));
}
