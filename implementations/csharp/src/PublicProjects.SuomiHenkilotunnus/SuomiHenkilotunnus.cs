// Personal Identity Code (HETU) — Finland.
//
// The C# twin of the Rust crate `suomi-henkilotunnus`: same rules, same error kinds, same worked
// examples. The contract is in spec/index.md.

using System;
using System.Diagnostics.CodeAnalysis;
using E = PublicProjects.SuomiHenkilotunnusError;

namespace PublicProjects;

/// <summary>
/// Why a Personal Identity Code (HETU) (Finland) failed validation: which rule it broke.
/// </summary>
/// <remarks>
/// <see cref="SuomiHenkilotunnus.Validate"/> reports the first rule broken. The members are the same in every
/// identifier package of this family, and match the Rust crates' <c>Error</c> variants. A value
/// carries no part of the rejected input, so it is safe to log.
/// </remarks>
public enum SuomiHenkilotunnusError
{
    /// <summary>
    /// Characters that cannot appear in this identifier. For this identifier: a character outside
    /// the identifier's alphabet, such as a letter where only digits belong, a lower-case letter,
    /// or a symbol.
    /// </summary>
    Characters,

    /// <summary>
    /// The wrong number of characters. For this identifier: too few or too many characters once
    /// separators are removed.
    /// </summary>
    Length,

    /// <summary>
    /// The check digit or check letter does not match. For this identifier: the check digit or
    /// check letter does not match the rest of the number, which usually means a typing mistake.
    /// </summary>
    Checksum,

    /// <summary>
    /// An embedded date of birth that is not a real calendar date. For this identifier: the
    /// embedded date of birth is not a real calendar date.
    /// </summary>
    Date,

    /// <summary>
    /// Another structural rule of the scheme (an unassigned prefix, a reserved block, an impossible
    /// serial). For this identifier: a rule of the scheme is broken, such as an unassigned prefix,
    /// a reserved block, a region code that does not exist, or a serial that is never issued.
    /// </summary>
    Structure,
}

/// <summary>
/// The exception thrown by <see cref="SuomiHenkilotunnus.Parse(string)"/>. Its <see cref="Error"/> names the
/// rule that failed, and its message is the fixed description of that rule: it never carries any
/// part of the rejected input, so it is safe to log.
/// </summary>
public sealed class SuomiHenkilotunnusException : FormatException
{
    /// <summary>Makes the exception for a failed validation with an unspecified rule.</summary>
    public SuomiHenkilotunnusException()
        : this(E.Characters)
    {
    }

    /// <summary>Makes the exception for one rule.</summary>
    /// <param name="error">The rule that failed.</param>
    public SuomiHenkilotunnusException(E error)
        : base(SuomiHenkilotunnus.Describe(error))
    {
        Error = error;
    }

    /// <summary>Makes the exception with a custom message.</summary>
    /// <param name="message">The message.</param>
    public SuomiHenkilotunnusException(string message)
        : base(message)
    {
    }

    /// <summary>Makes the exception with a custom message and an inner exception.</summary>
    /// <param name="message">The message.</param>
    /// <param name="innerException">The exception that caused this one.</param>
    public SuomiHenkilotunnusException(string message, Exception innerException)
        : base(message, innerException)
    {
    }

    /// <summary>The rule that failed.</summary>
    public E Error { get; }
}

/// <summary>
/// A Personal Identity Code (HETU) (Finland) that has passed Validate, held in its compact form,
/// together with the static functions that validate one.
/// </summary>
/// <remarks>
/// <para>
/// Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+
/// for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males
/// and even for females; for people born in Finland the range is 002–899), and Q is the check
/// character (a digit or letter from a defined alphabet). Example: 311280-888Y.
/// </para>
/// <para>
/// DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
/// three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
/// number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing
/// is re-cased.
/// </para>
/// <para>
/// The only ways to make a value are <see cref="Parse(string)"/> and
/// <see cref="TryParse(string?, out SuomiHenkilotunnus)"/>, and each validates first, so holding one proves the
/// value is well formed. Equality uses the compact form, so two spellings of the same identifier
/// are equal. A valid value is well formed; it does not prove that the identifier was issued.
/// </para>
/// </remarks>
/// <example>
/// <code>
/// SuomiHenkilotunnus.Validate("131052-308T"); // null
/// SuomiHenkilotunnus.Parse("131052-308T").Value; // "131052-308T"
/// </code>
/// </example>
public readonly struct SuomiHenkilotunnus : IEquatable<SuomiHenkilotunnus>, IParsable<SuomiHenkilotunnus>
{
    private readonly string? _value;

    private SuomiHenkilotunnus(string value)
    {
        _value = value;
    }

    /// <summary>The identifier in its <see cref="Compact"/> form.</summary>
    /// <remarks>The <c>default</c> value, which was never validated, gives an empty string.</remarks>
    public string Value => _value ?? string.Empty;

    /// <summary>
    /// Validates a Personal Identity Code (HETU) (Finland). The value is first reduced to its
    /// <see cref="Compact"/> form; the rules then run in order and the first one broken is
    /// returned.
    /// </summary>
    /// <remarks>
    /// The errors this identifier can report, in the order they are tried:
    /// <list type="bullet">
    /// <item><description><c>Characters</c>: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.</description></item>
    /// <item><description><c>Length</c>: too few or too many characters once separators are removed.</description></item>
    /// <item><description><c>Date</c>: the embedded date of birth is not a real calendar date.</description></item>
    /// <item><description><c>Structure</c>: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.</description></item>
    /// <item><description><c>Checksum</c>: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.</description></item>
    /// </list>
    /// </remarks>
    /// <param name="value">The identifier as typed or stored, with or without separators.</param>
    /// <returns>
    /// <c>null</c> when every rule passes, otherwise the first rule broken. A passing value is
    /// well formed; it is not proof that the identifier was issued.
    /// </returns>
    /// <exception cref="ArgumentNullException"><paramref name="value"/> is null.</exception>
    public static E? Validate(string value)
    {
        ArgumentNullException.ThrowIfNull(value);
        // Separators are removed first, then the identifier's own rules run on what remains.
        return ValidateCompact(CompactUnchecked(value));
    }

    /// <summary>True when <see cref="Validate"/> accepts the identifier.</summary>
    /// <param name="value">The identifier as typed or stored; null is not valid.</param>
    /// <returns>Whether the identifier is well formed.</returns>
    public static bool IsValid([NotNullWhen(true)] string? value) =>
        value is not null && Validate(value) is null;

    /// <summary>
    /// The identifier as the validator reads it: separators removed (removes spaces only, because
    /// "-" is a century sign); nothing else is touched.
    /// </summary>
    /// <remarks>
    /// <see cref="Validate"/> calls this first, and <see cref="SuomiHenkilotunnus"/> stores its result. It
    /// never fails on a string: validation, not normalization, decides whether a value is
    /// acceptable. Applying it twice gives the same result as applying it once.
    /// </remarks>
    /// <param name="value">The identifier as typed or stored.</param>
    /// <returns>The compact form.</returns>
    /// <exception cref="ArgumentNullException"><paramref name="value"/> is null.</exception>
    public static string Compact(string value)
    {
        ArgumentNullException.ThrowIfNull(value);
        return CompactUnchecked(value);
    }

    /// <summary>
    /// A short lower-case description of a rule, the same text as the Rust crate's
    /// <c>Display</c>. It never carries any part of the input.
    /// </summary>
    /// <param name="error">The rule.</param>
    /// <returns>The fixed description of the rule.</returns>
    public static string Describe(E error) => error switch
    {
        E.Characters => "characters that cannot appear in this identifier",
        E.Length => "the wrong number of characters",
        E.Checksum => "the check digit or check letter does not match",
        E.Date => "an embedded date that is not a real calendar date",
        E.Structure => "a structural rule of the scheme is broken",
        _ => throw new ArgumentOutOfRangeException(nameof(error)),
    };

    /// <summary>Validates the identifier and keeps its <see cref="Compact"/> form.</summary>
    /// <param name="value">The identifier as typed or stored.</param>
    /// <returns>The validated identifier.</returns>
    /// <exception cref="ArgumentNullException"><paramref name="value"/> is null.</exception>
    /// <exception cref="SuomiHenkilotunnusException">
    /// The identifier breaks a rule; <see cref="SuomiHenkilotunnusException.Error"/> names the first one.
    /// </exception>
    public static SuomiHenkilotunnus Parse(string value)
    {
        ArgumentNullException.ThrowIfNull(value);
        string normalized = CompactUnchecked(value);
        if (ValidateCompact(normalized) is { } error)
        {
            throw new SuomiHenkilotunnusException(error);
        }
        return new SuomiHenkilotunnus(normalized);
    }

    /// <summary>Validates the identifier and, when it passes, keeps its compact form.</summary>
    /// <param name="value">The identifier as typed or stored; null is not valid.</param>
    /// <param name="result">The validated identifier, or <c>default</c> when it is invalid.</param>
    /// <returns>Whether the identifier is well formed.</returns>
    public static bool TryParse([NotNullWhen(true)] string? value, out SuomiHenkilotunnus result)
    {
        if (value is not null)
        {
            string normalized = CompactUnchecked(value);
            if (ValidateCompact(normalized) is null)
            {
                result = new SuomiHenkilotunnus(normalized);
                return true;
            }
        }
        result = default;
        return false;
    }

    /// <inheritdoc cref="Parse(string)"/>
    /// <param name="s">The identifier as typed or stored.</param>
    /// <param name="provider">Ignored: the rules do not depend on culture.</param>
    static SuomiHenkilotunnus IParsable<SuomiHenkilotunnus>.Parse(string s, IFormatProvider? provider) => Parse(s);

    /// <inheritdoc cref="TryParse(string?, out SuomiHenkilotunnus)"/>
    /// <param name="s">The identifier as typed or stored.</param>
    /// <param name="provider">Ignored: the rules do not depend on culture.</param>
    /// <param name="result">The validated identifier, or <c>default</c> when it is invalid.</param>
    static bool IParsable<SuomiHenkilotunnus>.TryParse([NotNullWhen(true)] string? s, IFormatProvider? provider, out SuomiHenkilotunnus result) =>
        TryParse(s, out result);

    /// <summary>True when both hold the same compact form.</summary>
    /// <param name="other">The other identifier.</param>
    /// <returns>Whether the two are equal.</returns>
    public bool Equals(SuomiHenkilotunnus other) => string.Equals(Value, other.Value, StringComparison.Ordinal);

    /// <inheritdoc/>
    public override bool Equals(object? obj) => obj is SuomiHenkilotunnus other && Equals(other);

    /// <inheritdoc/>
    public override int GetHashCode() => StringComparer.Ordinal.GetHashCode(Value);

    /// <summary>The <see cref="Compact"/> form, without separators.</summary>
    /// <returns>The compact form.</returns>
    public override string ToString() => Value;

    /// <summary>True when both hold the same compact form.</summary>
    /// <param name="left">The first identifier.</param>
    /// <param name="right">The second identifier.</param>
    /// <returns>Whether the two are equal.</returns>
    public static bool operator ==(SuomiHenkilotunnus left, SuomiHenkilotunnus right) => left.Equals(right);

    /// <summary>True when the two hold different compact forms.</summary>
    /// <param name="left">The first identifier.</param>
    /// <param name="right">The second identifier.</param>
    /// <returns>Whether the two differ.</returns>
    public static bool operator !=(SuomiHenkilotunnus left, SuomiHenkilotunnus right) => !left.Equals(right);

    // -----------------------------------------------------------------------------------------
    // The validator. It receives the compact form and applies the scheme's rules in order,
    // returning the first rule broken, or null when every rule passes. It returns exactly what
    // the Rust crate's validator returns for the same input.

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

    // -----------------------------------------------------------------------------------------
    // Private helpers. Each identifier package carries its own copy of the helpers it uses, so
    // the packages share no code and have no dependencies.

    /// <summary>True when <paramref name="s"/> is non-empty and every character is an ASCII digit.</summary>
    private static bool IsDigits(string s)
    {
        if (s.Length == 0)
        {
            return false;
        }
        foreach (var c in s)
        {
            if (c is < '0' or > '9')
            {
                return false;
            }
        }
        return true;
    }

    /// <summary>The decimal value of an all-digit string; a value too large for a long saturates.</summary>
    private static long Number(string s)
    {
        long n = 0;
        foreach (var c in s)
        {
            long d = (c - '0') & 0xFFFF;
            n = n > (long.MaxValue - d) / 10 ? long.MaxValue : n * 10 + d;
        }
        return n;
    }

    /// <summary>The decimal value of a short all-digit field (a day, a month, a year).</summary>
    private static int Field(string s) => (int)Math.Min(Number(s), int.MaxValue);

    /// <summary>True when year, month (1 to 12) and day name a real calendar day; the year is a full year.</summary>
    private static bool IsCalendarDate(int year, int month, int day)
    {
        var leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
        var last = month switch
        {
            1 or 3 or 5 or 7 or 8 or 10 or 12 => 31,
            4 or 6 or 9 or 11 => 30,
            2 => leap ? 29 : 28,
            _ => 0,
        };
        return day >= 1 && day <= last;
    }
}
