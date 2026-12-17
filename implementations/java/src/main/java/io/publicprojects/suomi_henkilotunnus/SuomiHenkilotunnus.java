package io.publicprojects.suomi_henkilotunnus;

import java.util.Objects;
import java.util.Optional;

/**
 * A Personal Identity Code (HETU) (Finland) that has passed validate, held in its compact form,
 * together with the static methods that validate one.
 *
 * <p>DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
 * three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
 * number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing
 * is re-cased.
 *
 * <p>The constructor is private: the only ways to make a value are {@link #parse(String)} and
 * {@link #tryParse(String)}, and both validate first, so holding one proves the value is well
 * formed. Equality uses the compact form, so two spellings of the same identifier are equal.
 *
 * <pre>{@code
 * SuomiHenkilotunnus.validate("131052-308T"); // Optional.empty
 * SuomiHenkilotunnus.parse("131052-308T").value(); // "131052-308T"
 * }</pre>
 */
public final class SuomiHenkilotunnus implements Comparable<SuomiHenkilotunnus> {
    private final String value;

    private SuomiHenkilotunnus(String value) {
        this.value = value;
    }

    /**
     * Validates a Personal Identity Code (HETU) (Finland). The value is first reduced to
     * its {@link #compact(String)} form; the rules then run in order and the first one broken is
     * returned. The errors this identifier can report, in that order:
     *
     * <ul>
     *   <li>{@link ErrorKind#CHARACTERS}: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.</li>
     *   <li>{@link ErrorKind#LENGTH}: too few or too many characters once separators are removed.</li>
     *   <li>{@link ErrorKind#DATE}: the embedded date of birth is not a real calendar date.</li>
     *   <li>{@link ErrorKind#STRUCTURE}: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.</li>
     *   <li>{@link ErrorKind#CHECKSUM}: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.</li>
     * </ul>
     *
     * @param value the identifier as typed or stored, with or without separators
     * @return empty when every rule passes, otherwise the first rule broken. A passing value is
     *     well formed; it is not proof that the identifier was issued.
     * @throws NullPointerException if {@code value} is null
     */
    public static Optional<ErrorKind> validate(String value) {
        Objects.requireNonNull(value, "value");
        // Separators are removed first, then the identifier's own rules run on what remains.
        return Optional.ofNullable(validateCompact(compactUnchecked(value)));
    }

    /**
     * True when {@link #validate(String)} accepts the identifier.
     *
     * @param value the identifier as typed or stored
     * @return whether the identifier is well formed
     * @throws NullPointerException if {@code value} is null
     */
    public static boolean isValid(String value) {
        return validate(value).isEmpty();
    }

    /**
     * The identifier as the validator reads it: separators removed (removes spaces only, because
     * "-" is a century sign); nothing else is touched.
     *
     * <p>{@link #validate(String)} calls this first, and {@link SuomiHenkilotunnus} stores its result. It
     * never fails on a string: validation, not normalization, decides whether a value is
     * acceptable. Applying it twice gives the same result as applying it once.
     *
     * @param value the identifier as typed or stored
     * @return the compact form
     * @throws NullPointerException if {@code value} is null
     */
    public static String compact(String value) {
        Objects.requireNonNull(value, "value");
        return compactUnchecked(value);
    }

    /**
     * Validates the identifier and keeps its {@link #compact(String)} form.
     *
     * @param value the identifier as typed or stored
     * @return the validated identifier
     * @throws IdentifierException naming the first rule broken
     * @throws NullPointerException if {@code value} is null
     */
    public static SuomiHenkilotunnus parse(String value) {
        Objects.requireNonNull(value, "value");
        String normalized = compactUnchecked(value);
        ErrorKind error = validateCompact(normalized);
        if (error != null) {
            throw new IdentifierException(error);
        }
        return new SuomiHenkilotunnus(normalized);
    }

    /**
     * Like {@link #parse(String)}, but returns an empty {@code Optional} instead of throwing
     * for an invalid value.
     *
     * @param value the identifier as typed or stored
     * @return the validated identifier, or empty
     * @throws NullPointerException if {@code value} is null
     */
    public static Optional<SuomiHenkilotunnus> tryParse(String value) {
        Objects.requireNonNull(value, "value");
        String normalized = compactUnchecked(value);
        return validateCompact(normalized) == null ? Optional.of(new SuomiHenkilotunnus(normalized)) : Optional.empty();
    }

    /**
     * The identifier in its {@link #compact(String)} form.
     *
     * @return the compact form
     */
    public String value() {
        return value;
    }

    /** True when both hold the same compact form. */
    @Override
    public boolean equals(Object other) {
        return other instanceof SuomiHenkilotunnus that && value.equals(that.value);
    }

    @Override
    public int hashCode() {
        return value.hashCode();
    }

    /** Orders by the compact form. */
    @Override
    public int compareTo(SuomiHenkilotunnus other) {
        return value.compareTo(other.value);
    }

    /** The {@link #compact(String)} form, without separators. */
    @Override
    public String toString() {
        return value;
    }

    // -----------------------------------------------------------------------------------------
    // The validator. It receives the compact form and applies the scheme's rules in order,
    // returning the first rule broken, or null when every rule passes. It returns exactly what
    // the Rust crate's validator returns for the same input.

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

    // -----------------------------------------------------------------------------------------
    // Private helpers. Each identifier package carries its own copy of the helpers it uses, so
    // the packages share no code and have no dependencies.

    /** True when {@code s} is non-empty and every character is an ASCII digit. */
    private static boolean isDigits(String s) {
        if (s.isEmpty()) {
            return false;
        }
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c < '0' || c > '9') {
                return false;
            }
        }
        return true;
    }

    /** The decimal value of an all-digit string; a value too large for a long saturates. */
    private static long number(String s) {
        long n = 0;
        for (int i = 0; i < s.length(); i++) {
            int d = (s.charAt(i) - '0') & 0xFFFF;
            n = n > (Long.MAX_VALUE - d) / 10 ? Long.MAX_VALUE : n * 10 + d;
        }
        return n;
    }

    /** The decimal value of a short all-digit field (a day, a month, a year). */
    private static int field(String s) {
        return (int) Math.min(number(s), Integer.MAX_VALUE);
    }

    /** True when year, month (1 to 12) and day name a real calendar day; the year is a full year. */
    private static boolean isCalendarDate(int year, int month, int day) {
        boolean leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
        int last = switch (month) {
            case 1, 3, 5, 7, 8, 10, 12 -> 31;
            case 4, 6, 9, 11 -> 30;
            case 2 -> leap ? 29 : 28;
            default -> 0;
        };
        return day >= 1 && day <= last;
    }
}
