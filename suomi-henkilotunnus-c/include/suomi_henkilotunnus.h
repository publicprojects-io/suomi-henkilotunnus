/**
 * @file suomi_henkilotunnus.h
 * @brief Validate the Personal Identity Code (HETU) of Finland (Henkilötunnus (HETU)).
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
 * The rules are tried in order and the first one broken is reported:
 *
 * - SUOMI_HENKILOTUNNUS_CHARACTERS: a character outside the identifier's alphabet, such as a letter
 *   where only digits belong, a lower-case letter, or a symbol.
 * - SUOMI_HENKILOTUNNUS_LENGTH: too few or too many characters once separators are removed.
 * - SUOMI_HENKILOTUNNUS_DATE: the embedded date of birth is not a real calendar date.
 * - SUOMI_HENKILOTUNNUS_STRUCTURE: a rule of the scheme is broken, such as an unassigned prefix, a
 *   reserved block, a region code that does not exist, or a serial that is never issued.
 * - SUOMI_HENKILOTUNNUS_CHECKSUM: the check digit or check letter does not match the rest of the
 *   number, which usually means a typing mistake.
 *
 * Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
 * that passes is well formed; it does not prove that the identifier was issued.
 *
 * Strings are NUL-terminated and read as bytes (UTF-8), exactly as the Rust crate reads its
 * &str. Every function is total: it returns for any string of any length and any bytes, never
 * reads or writes out of bounds, and keeps no state, so it is safe to call from any thread.
 *
 * This library is the C twin of the Rust crate suomi-henkilotunnus: same rules, same error kinds,
 * same worked examples. The contract is in spec/index.md.
 */
#ifndef SUOMI_HENKILOTUNNUS_H
#define SUOMI_HENKILOTUNNUS_H

#include <stdbool.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * The result of validation: SUOMI_HENKILOTUNNUS_OK, or why the identifier failed (which rule it
 * broke).
 *
 * The error kinds are the same in every identifier library of this family, and match the Rust
 * crates' Error variants. Describe one with suomi_henkilotunnus_describe(); the description never
 * contains any part of the input, so it is safe to log.
 */
typedef enum suomi_henkilotunnus_result {
    /** Every rule passes: the value is well formed. */
    SUOMI_HENKILOTUNNUS_OK = 0,
    /**
     * Characters: Characters that cannot appear in this identifier. For this identifier: a
     * character outside the identifier's alphabet, such as a letter where only digits belong, a
     * lower-case letter, or a symbol.
     */
    SUOMI_HENKILOTUNNUS_CHARACTERS = 1,
    /**
     * Length: The wrong number of characters. For this identifier: too few or too many characters
     * once separators are removed.
     */
    SUOMI_HENKILOTUNNUS_LENGTH = 2,
    /**
     * Checksum: The check digit or check letter does not match. For this identifier: the check
     * digit or check letter does not match the rest of the number, which usually means a typing
     * mistake.
     */
    SUOMI_HENKILOTUNNUS_CHECKSUM = 3,
    /**
     * Date: An embedded date of birth that is not a real calendar date. For this identifier: the
     * embedded date of birth is not a real calendar date.
     */
    SUOMI_HENKILOTUNNUS_DATE = 4,
    /**
     * Structure: Another structural rule of the scheme (an unassigned prefix, a reserved block, an
     * impossible serial). For this identifier: a rule of the scheme is broken, such as an
     * unassigned prefix, a reserved block, a region code that does not exist, or a serial that is
     * never issued.
     */
    SUOMI_HENKILOTUNNUS_STRUCTURE = 5,
} suomi_henkilotunnus_result;

/**
 * The size of suomi_henkilotunnus_value::compact: longer than the compact form of any valid value.
 */
#define SUOMI_HENKILOTUNNUS_VALUE_CAPACITY 64

/**
 * A Personal Identity Code (HETU) (Finland) that has passed suomi_henkilotunnus_validate(), held in
 * its compact form. Make one with suomi_henkilotunnus_parse(); two spellings of one identifier give
 * equal compact strings (compare them with strcmp).
 */
typedef struct suomi_henkilotunnus_value {
    /** The compact form, NUL-terminated. */
    char compact[SUOMI_HENKILOTUNNUS_VALUE_CAPACITY];
} suomi_henkilotunnus_value;

/**
 * Validates a Personal Identity Code (HETU) (Finland). The value is first reduced to its compact
 * form (see suomi_henkilotunnus_compact()); the rules then run in order and the first one broken is
 * returned. A passing value is well formed; it is not proof that the identifier was issued.
 *
 * @param value A NUL-terminated string, read as UTF-8 bytes. NULL is rejected as
 *              SUOMI_HENKILOTUNNUS_CHARACTERS.
 * @return SUOMI_HENKILOTUNNUS_OK when every rule passes, otherwise the kind of the first rule
 *     broken.
 */
suomi_henkilotunnus_result suomi_henkilotunnus_validate(const char *value);

/**
 * True when suomi_henkilotunnus_validate() returns SUOMI_HENKILOTUNNUS_OK.
 *
 * @param value A NUL-terminated string, or NULL (which is not valid).
 */
bool suomi_henkilotunnus_is_valid(const char *value);

/**
 * As suomi_henkilotunnus_validate(), for a string given by its bytes and length rather than
 * NUL-terminated, so
 * it may contain NUL bytes (which no identifier allows).
 *
 * @param value  The bytes of the string; NULL is rejected as SUOMI_HENKILOTUNNUS_CHARACTERS.
 * @param length The number of bytes.
 */
suomi_henkilotunnus_result suomi_henkilotunnus_validate_n(const char *value, size_t length);

/**
 * True when suomi_henkilotunnus_validate_n() returns SUOMI_HENKILOTUNNUS_OK.
 *
 * @param value  The bytes of the string, or NULL (which is not valid).
 * @param length The number of bytes.
 */
bool suomi_henkilotunnus_is_valid_n(const char *value, size_t length);

/**
 * Writes the form that is validated and stored. The identifier as the validator reads it:
 * separators removed (removes spaces only, because "-" is a century sign); nothing else is touched.
 * It never fails: validation, not normalization, decides whether a value is acceptable. Applying it
 * twice gives the same result as applying it once.
 *
 * It behaves like snprintf: it returns the length of the whole compact form (without the NUL)
 * and, when out_size is not zero, writes as much of it as fits in out_size - 1 bytes followed by
 * a NUL. The result was cut short exactly when the return value is out_size or more; a cut may
 * fall inside a multi-byte character. Nothing is written when out_size is zero.
 *
 * @param value    A NUL-terminated string; NULL compacts to the empty string.
 * @param out      The buffer to write to; may be NULL (nothing is written).
 * @param out_size The size of out in bytes.
 * @return The length of the compact form, which may be more than out_size - 1.
 */
size_t suomi_henkilotunnus_compact(const char *value, char *out, size_t out_size);

/**
 * As suomi_henkilotunnus_compact(), for a string given by its bytes and length rather than
 * NUL-terminated. A NUL
 * byte in the value is kept in the compact form like any other non-separator byte, so use the
 * returned length rather than strlen on the result.
 *
 * @param value    The bytes of the string; NULL compacts to the empty string.
 * @param length   The number of bytes.
 * @param out      The buffer to write to; may be NULL (nothing is written).
 * @param out_size The size of out in bytes.
 * @return The length of the compact form, which may be more than out_size - 1.
 */
size_t suomi_henkilotunnus_compact_n(const char *value, size_t length, char *out, size_t out_size);

/**
 * Validates the value as suomi_henkilotunnus_validate() does and, when it is valid, keeps its
 * compact form.
 *
 * @param value A NUL-terminated string, or NULL (rejected as SUOMI_HENKILOTUNNUS_CHARACTERS).
 * @param out   Receives the compact form when the result is SUOMI_HENKILOTUNNUS_OK, and the empty
 *              string
 *              otherwise; NULL is rejected as SUOMI_HENKILOTUNNUS_CHARACTERS.
 * @return The same result as suomi_henkilotunnus_validate().
 */
suomi_henkilotunnus_result suomi_henkilotunnus_parse(const char *value, suomi_henkilotunnus_value *out);

/**
 * A short lower-case description of a result, the same text as the Rust crate's Display for
 * the matching Error (and "valid" for SUOMI_HENKILOTUNNUS_OK). It never contains any part of the
 * input.
 *
 * @param result A suomi_henkilotunnus_result value.
 * @return A static string; "unknown result" for a value outside the enum.
 */
const char *suomi_henkilotunnus_describe(suomi_henkilotunnus_result result);

#ifdef __cplusplus
}
#endif

#endif /* SUOMI_HENKILOTUNNUS_H */
