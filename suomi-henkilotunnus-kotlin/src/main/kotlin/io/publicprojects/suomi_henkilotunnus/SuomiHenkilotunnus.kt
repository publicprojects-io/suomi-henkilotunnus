package io.publicprojects.suomi_henkilotunnus

/**
 * A Personal Identity Code (HETU) (Finland) that has passed validate, held in its compact form; its
 * companion object holds the functions that validate one.
 *
 * Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+
 * for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males and
 * even for females; for people born in Finland the range is 002–899), and Q is the check character
 * (a digit or letter from a defined alphabet). Example: 311280-888Y.
 *
 * DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
 * three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
 * number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing
 * is re-cased.
 *
 * Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
 * that passes is well formed; it does not prove that the identifier was issued.
 *
 * The constructor is private: the only ways to make a value are [parse] and [parseOrNull], and
 * both validate first, so holding one proves the value is well formed. Equality uses the compact
 * form, so two spellings of the same identifier are equal. This is a plain class rather than a
 * value class so that Java callers see ordinary method names.
 *
 * This package is the Kotlin twin of the Rust crate `suomi-henkilotunnus`: same rules, same error
 * kinds, same worked examples. The contract is in `spec/index.md`.
 *
 * ```kotlin
 * SuomiHenkilotunnus.validate("131052-308T") // null
 * SuomiHenkilotunnus.parse("131052-308T").value // "131052-308T"
 * ```
 *
 * @property value The identifier in its [compact] form.
 */
class SuomiHenkilotunnus private constructor(val value: String) : Comparable<SuomiHenkilotunnus> {
    /** True when both hold the same compact form. */
    override fun equals(other: Any?): Boolean = other is SuomiHenkilotunnus && value == other.value

    override fun hashCode(): Int = value.hashCode()

    /** Orders by the compact form. */
    override fun compareTo(other: SuomiHenkilotunnus): Int = value.compareTo(other.value)

    /** The [compact] form, without separators. */
    override fun toString(): String = value

    companion object {
        /**
         * Validates a Personal Identity Code (HETU) (Finland). The value is first
         * reduced to its [compact] form; the rules then run in order and the first one broken is
         * returned. The errors this identifier can report, in that order:
         *
         * - [ErrorKind.CHARACTERS]: a character outside the identifier's alphabet, such as a letter
         *   where only digits belong, a lower-case letter, or a symbol.
         * - [ErrorKind.LENGTH]: too few or too many characters once separators are removed.
         * - [ErrorKind.DATE]: the embedded date of birth is not a real calendar date.
         * - [ErrorKind.STRUCTURE]: a rule of the scheme is broken, such as an unassigned prefix, a
         *   reserved block, a region code that does not exist, or a serial that is never issued.
         * - [ErrorKind.CHECKSUM]: the check digit or check letter does not match the rest of the
         *   number, which usually means a typing mistake.
         *
         * @param value the identifier as typed or stored, with or without separators
         * @return null when every rule passes, otherwise the first rule broken. A passing value is
         *     well formed; it is not proof that the identifier was issued.
         */
        @JvmStatic
        fun validate(value: String): ErrorKind? =
            // Separators are removed first, then the identifier's own rules run on what remains.
            validateCompact(compactUnchecked(value))

        /**
         * True when [validate] accepts the identifier.
         *
         * @param value the identifier as typed or stored
         */
        @JvmStatic
        fun isValid(value: String): Boolean = validate(value) == null

        /**
         * The identifier as the validator reads it: separators removed (removes spaces only,
         * because "-" is a century sign); nothing else is touched.
         *
         * [validate] calls this first, and [SuomiHenkilotunnus] stores its result. It never fails
         * on a string: validation, not normalization, decides whether a value is acceptable.
         * Applying it twice gives the same result as applying it once.
         *
         * @param value the identifier as typed or stored
         * @return the compact form
         */
        @JvmStatic
        fun compact(value: String): String = compactUnchecked(value)

        /**
         * Validates the identifier and keeps its [compact] form.
         *
         * @param value the identifier as typed or stored
         * @return the validated identifier
         * @throws IdentifierException naming the first rule broken
         */
        @JvmStatic
        fun parse(value: String): SuomiHenkilotunnus {
            validate(value)?.let { throw IdentifierException(it) }
            return SuomiHenkilotunnus(compactUnchecked(value))
        }

        /**
         * Like [parse], but returns null instead of throwing for an invalid value.
         *
         * @param value the identifier as typed or stored
         * @return the validated identifier, or null
         */
        @JvmStatic
        fun parseOrNull(value: String): SuomiHenkilotunnus? = if (isValid(value)) SuomiHenkilotunnus(compactUnchecked(value)) else null

        // -------------------------------------------------------------------------------------
        // The validator. It receives the compact form and applies the scheme's rules in order,
        // returning the first rule broken, or null when every rule passes. It returns exactly
        // what the Rust crate's validator returns for the same input.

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
    }
}

// ---------------------------------------------------------------------------------------------
// Private helpers. Each identifier package carries its own copy of the helpers it uses, so the
// packages share no code and have no dependencies beyond the Kotlin standard library.

/** True when [s] is non-empty and every character is an ASCII digit. */
private fun isDigits(s: String): Boolean = s.isNotEmpty() && s.all { it in '0'..'9' }

/** The decimal value of an all-digit string; a value too large for a Long saturates. */
private fun number(s: String): Long {
    var n = 0L
    for (c in s) {
        val d = (c.code - '0'.code) and 0xFFFF
        n = if (n > (Long.MAX_VALUE - d) / 10) Long.MAX_VALUE else n * 10 + d
    }
    return n
}

/** The decimal value of a short all-digit field (a day, a month, a year). */
private fun field(s: String): Int = minOf(number(s), Int.MAX_VALUE.toLong()).toInt()

/** True when [year], [month] (1 to 12) and [day] name a real calendar day; the year is a full year. */
private fun isCalendarDate(year: Int, month: Int, day: Int): Boolean {
    val leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
    val last = when (month) {
        1, 3, 5, 7, 8, 10, 12 -> 31
        4, 6, 9, 11 -> 30
        2 -> if (leap) 29 else 28
        else -> 0
    }
    return day in 1..last
}
