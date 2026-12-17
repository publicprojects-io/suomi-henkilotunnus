<?php

declare(strict_types=1);

namespace PublicProjects\SuomiHenkilotunnus;

use JsonSerializable;
use Stringable;

/**
 * A Personal Identity Code (HETU) (Finland) that has passed validate(), held in its compact form,
 * together with the static methods that validate one.
 *
 * Henkilötunnus (HETU) (Suomi). DDMMYY, a century sign (+ for the 1800s; - and U to Y for the
 * 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character:
 * the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY.
 * Letters are upper case; nothing is re-cased.
 *
 * The constructor is private: the only ways to make a value are parse() and tryParse(), and both
 * validate first, so holding one proves the value is well formed. Equality uses the compact
 * form, so two spellings of the same identifier are equal.
 *
 * Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
 * that passes is well formed; it does not prove that the identifier was issued.
 *
 * This package is the PHP twin of the Rust crate suomi-henkilotunnus: same rules, same error kinds,
 * same worked examples. The contract is in spec/index.md.
 *
 * ```php
 * SuomiHenkilotunnus::validate('131052-308T'); // null
 * SuomiHenkilotunnus::parse('131052-308T')->value(); // '131052-308T'
 * ```
 */
final class SuomiHenkilotunnus implements JsonSerializable, Stringable
{
    private function __construct(private readonly string $value)
    {
    }

    /**
     * Validates a Personal Identity Code (HETU) (Finland). The value is first reduced to its
     * compact() form; the rules then run in order and the first one broken is returned. The errors
     * this identifier can report, in that order:
     *
     * - ErrorKind::Characters: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
     * - ErrorKind::Length: too few or too many characters once separators are removed.
     * - ErrorKind::Date: the embedded date of birth is not a real calendar date.
     * - ErrorKind::Structure: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
     * - ErrorKind::Checksum: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
     *
     * @param string $value the identifier as typed or stored, with or without separators
     * @return ErrorKind|null null when every rule passes, otherwise the first rule broken. A
     *     passing value is well formed; it is not proof that the identifier was issued.
     */
    public static function validate(string $value): ?ErrorKind
    {
        // Separators are removed first, then the identifier's own rules run on what remains.
        return self::validateCompact(self::compactUnchecked($value));
    }

    /**
     * True when validate() accepts the identifier.
     *
     * @param string $value the identifier as typed or stored
     */
    public static function isValid(string $value): bool
    {
        return self::validate($value) === null;
    }

    /**
     * The identifier as the validator reads it: separators removed (removes spaces only, because
     * "-" is a century sign); nothing else is touched.
     *
     * validate() calls this first, and SuomiHenkilotunnus stores its result. It never fails on a string:
     * validation, not normalization, decides whether a value is acceptable. Applying it twice
     * gives the same result as applying it once.
     *
     * @param string $value the identifier as typed or stored
     */
    public static function compact(string $value): string
    {
        return self::compactUnchecked($value);
    }

    /**
     * Validates the identifier and keeps its compact() form.
     *
     * @param string $value the identifier as typed or stored
     * @throws IdentifierException naming the first rule broken
     */
    public static function parse(string $value): self
    {
        $error = self::validate($value);
        if ($error !== null) {
            throw new IdentifierException($error);
        }
        return new self(self::compactUnchecked($value));
    }

    /**
     * Like parse(), but returns null instead of throwing for an invalid value.
     *
     * @param string $value the identifier as typed or stored
     */
    public static function tryParse(string $value): ?self
    {
        return self::isValid($value) ? new self(self::compactUnchecked($value)) : null;
    }

    /**
     * The identifier in its compact() form.
     */
    public function value(): string
    {
        return $this->value;
    }

    /**
     * True when $other is a SuomiHenkilotunnus holding the same compact form.
     */
    public function equals(mixed $other): bool
    {
        return $other instanceof self && $other->value === $this->value;
    }

    /**
     * The compact() form, without separators.
     */
    public function __toString(): string
    {
        return $this->value;
    }

    /**
     * The compact() form, so json_encode() writes the identifier as a string.
     */
    public function jsonSerialize(): string
    {
        return $this->value;
    }

    // -----------------------------------------------------------------------------------------
    // The validator. It receives the compact form and applies the scheme's rules in order,
    // returning the first rule broken, or null when every rule passes. It returns exactly what
    // the Rust crate's validator returns for the same input.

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

    // -----------------------------------------------------------------------------------------
    // Private helpers. Each identifier package carries its own copy of the helpers it uses, so
    // the packages share no code and have no dependencies.

    /**
     * True when $s is non-empty and every byte is an ASCII digit.
     */
    private static function isDigits(string $s): bool
    {
        $n = strlen($s);
        if ($n === 0) {
            return false;
        }
        for ($i = 0; $i < $n; $i++) {
            $b = ord($s[$i]);
            if ($b < 0x30 || $b > 0x39) {
                return false;
            }
        }
        return true;
    }

    /**
     * True when $s is non-empty and every byte is an ASCII digit or upper-case letter.
     */
    private static function isUpperAlnum(string $s): bool
    {
        $n = strlen($s);
        if ($n === 0) {
            return false;
        }
        for ($i = 0; $i < $n; $i++) {
            $b = ord($s[$i]);
            if (!(($b >= 0x30 && $b <= 0x39) || ($b >= 0x41 && $b <= 0x5A))) {
                return false;
            }
        }
        return true;
    }

    /**
     * The decimal value of an all-digit string; a value too large saturates.
     */
    private static function number(string $s): int
    {
        $n = 0;
        $len = strlen($s);
        for ($i = 0; $i < $len; $i++) {
            $d = (ord($s[$i]) - 0x30) & 0xFF;
            $n = $n > intdiv(PHP_INT_MAX - $d, 10) ? PHP_INT_MAX : $n * 10 + $d;
        }
        return $n;
    }

    /**
     * The decimal value of a short all-digit field (a day, a month, a year); saturates at the
     * largest 32-bit unsigned value, as Rust's u32 does.
     */
    private static function field(string $s): int
    {
        return min(self::number($s), 0xFFFFFFFF);
    }

    /**
     * True when year, month (1 to 12) and day name a real calendar day; the year is a full year.
     */
    private static function isCalendarDate(int $year, int $month, int $day): bool
    {
        $leap = ($year % 4 === 0 && $year % 100 !== 0) || $year % 400 === 0;
        $last = match ($month) {
            1, 3, 5, 7, 8, 10, 12 => 31,
            4, 6, 9, 11 => 30,
            2 => $leap ? 29 : 28,
            default => 0,
        };
        return $day >= 1 && $day <= $last;
    }

    /**
     * The number of Unicode characters in $s, as Rust's chars().count(): every byte that does not
     * continue a UTF-8 sequence starts a character.
     */
    private static function charCount(string $s): int
    {
        $count = 0;
        $n = strlen($s);
        for ($i = 0; $i < $n; $i++) {
            if ((ord($s[$i]) & 0xC0) !== 0x80) {
                $count++;
            }
        }
        return $count;
    }
}
