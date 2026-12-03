/*
 * suomi_henkilotunnus.c: the Personal Identity Code (HETU) (Finland) validator.
 *
 * The C twin of the Rust crate suomi-henkilotunnus; the public API is documented in
 * include/suomi_henkilotunnus.h and
 * the contract in spec/index.md. Every helper here is static: the only visible symbols are the
 * suomi_henkilotunnus_ functions declared in the header.
 */
#include "suomi_henkilotunnus.h"

#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* The size of the stack buffer validation compacts into. A longer compact form (far longer
 * than any identifier) is built on the heap, so that the answer is the Rust crate's for every
 * input, however long. */
#define COMPACT_STACK_BUFFER 256

/* ---------------------------------------------------------------------------------------------
 * Private helpers. Each identifier library carries its own copy of the helpers it uses, so the
 * libraries share no code and have no dependencies. */

/* Writes byte c at position at of a compact form being built in out (out_size bytes), when it
 * fits with room left for the terminating NUL; otherwise does nothing. Every compact function
 * writes through emit, so a short buffer is never overrun, and returns the full length. */
static void emit(char *out, size_t out_size, size_t at, char c) {
    if (out != NULL && at + 1 < out_size) {
        out[at] = c;
    }
}

/* True when byte c is an ASCII digit. */
static bool is_digit(char c) {
    return c >= '0' && c <= '9';
}

/* True when byte c is an ASCII upper-case letter. */
static bool is_upper_letter(char c) {
    return c >= 'A' && c <= 'Z';
}

/* True when s (n bytes) is non-empty and every byte is an ASCII digit. */
static bool is_digits(const char *s, size_t n) {
    if (n == 0) {
        return false;
    }
    for (size_t i = 0; i < n; i++) {
        if (!is_digit(s[i])) {
            return false;
        }
    }
    return true;
}

/* True when every byte of s (n bytes) is ASCII (Rust's str::is_ascii; true when empty). */
static bool is_ascii(const char *s, size_t n) {
    for (size_t i = 0; i < n; i++) {
        if ((unsigned char)s[i] >= 0x80) {
            return false;
        }
    }
    return true;
}

/* The number of characters (Unicode code points) of the UTF-8 string s (n bytes), as Rust's
 * s.chars().count(): every byte that is not a continuation byte (10xxxxxx) starts one. */
static size_t char_count(const char *s, size_t n) {
    size_t count = 0;
    for (size_t i = 0; i < n; i++) {
        if (((unsigned char)s[i] & 0xC0) != 0x80) {
            count++;
        }
    }
    return count;
}

/* The decimal value of an all-digit string s (n bytes); long input saturates. */
static uint64_t number(const char *s, size_t n) {
    uint64_t value = 0;
    for (size_t i = 0; i < n; i++) {
        uint64_t d = (uint64_t)(unsigned char)((unsigned char)s[i] - '0');
        if (value > (UINT64_MAX - d) / 10) {
            value = UINT64_MAX;
        } else {
            value = value * 10 + d;
        }
    }
    return value;
}

/* The decimal value of a short all-digit field (a day, a month, a year); saturates at
 * UINT32_MAX. */
static uint32_t field(const char *s, size_t n) {
    uint64_t value = number(s, n);
    return value > UINT32_MAX ? UINT32_MAX : (uint32_t)value;
}

/* True when year, month (1 to 12) and day name a real calendar day; the year is a full year. */
static bool is_calendar_date(uint32_t year, uint32_t month, uint32_t day) {
    bool leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
    uint32_t last;
    switch (month) {
    case 1: case 3: case 5: case 7: case 8: case 10: case 12:
        last = 31;
        break;
    case 4: case 6: case 9: case 11:
        last = 30;
        break;
    case 2:
        last = leap ? 29 : 28;
        break;
    default:
        return false;
    }
    return day >= 1 && day <= last;
}

/* ---------------------------------------------------------------------------------------------
 * The compact form, built into a caller's buffer. */

static size_t compact_unchecked(const char *value, size_t length, char *out, size_t out_size);

/* The compact form of value (length bytes) as a NUL-terminated string of *len bytes: in buf
 * (buf_size bytes) when it fits, otherwise in a new heap block that the caller frees. NULL only
 * when that heap allocation fails. */
static char *compact_view(const char *value, size_t length, char *buf, size_t buf_size, size_t *len) {
    size_t n = compact_unchecked(value, length, buf, buf_size);
    *len = n;
    if (n < buf_size) {
        buf[n] = '\0';
        return buf;
    }
    char *heap = malloc(n + 1);
    if (heap == NULL) {
        return NULL;
    }
    (void)compact_unchecked(value, length, heap, n + 1);
    heap[n] = '\0';
    return heap;
}

/* ---------------------------------------------------------------------------------------------
 * The validator. It receives the compact form (s, n bytes; s[n] is NUL) and applies the
 * scheme's rules in order, returning the first rule broken, or SUOMI_HENKILOTUNNUS_OK when every
 * rule passes. It
 * returns exactly what the Rust crate's validator returns for the same input. */

static suomi_henkilotunnus_result validate_compact(const char *s, size_t n) {
    // Work on bytes so single positions can be matched directly.
    // Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    // sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    // digits (individual number); position 11 a digit or upper-case check character.
    bool shape = is_ascii(s, n)
        && n == 11
        && is_digits(s, 6)
        && (s[6] == '+' || s[6] == '-' || (s[6] >= 'A' && s[6] <= 'F') || (s[6] >= 'U' && s[6] <= 'Y'))
        && is_digits(s + 7, 3)
        && (is_digit(s[10]) || is_upper_letter(s[10]));
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as Characters; any other length is Length.
    if (!shape) {
        return char_count(s, n) == 11 ? SUOMI_HENKILOTUNNUS_CHARACTERS : SUOMI_HENKILOTUNNUS_LENGTH;
    }
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    uint32_t century;
    if (s[6] == '+') {
        century = 1800;
    } else if (s[6] >= 'A' && s[6] <= 'F') {
        century = 2000;
    } else {
        century = 1900;
    }
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if (!is_calendar_date(century + field(s + 4, 2), field(s + 2, 2), field(s, 2))) {
        return SUOMI_HENKILOTUNNUS_DATE;
    }
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    uint32_t serial = field(s + 7, 3);
    if (!(serial >= 2 && serial <= 899)) {
        return SUOMI_HENKILOTUNNUS_STRUCTURE;
    }
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    char nine[9];
    memcpy(nine, s, 6);
    memcpy(nine + 6, s + 7, 3);
    uint64_t value = number(nine, 9);
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    static const char table[] = "0123456789ABCDEFHJKLMNPRSTUVWXY";
    // The remainder modulo 31 picks the character (it is always below 31, so the fallback
    // to 0 is never used).
    size_t index = (size_t)(value % 31);
    // Position 11 must be that character; otherwise Checksum.
    return table[index] == s[10] ? SUOMI_HENKILOTUNNUS_OK : SUOMI_HENKILOTUNNUS_CHECKSUM;
}
static size_t compact_unchecked(const char *value, size_t length, char *out, size_t out_size) {
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    size_t len = 0;
    for (size_t i = 0; i < length; i++) {
        if (value[i] != ' ') {
            emit(out, out_size, len++, value[i]);
        }
    }
    return len;
}

/* ---------------------------------------------------------------------------------------------
 * The public API. */

suomi_henkilotunnus_result suomi_henkilotunnus_validate(const char *value) {
    if (value == NULL) {
        return SUOMI_HENKILOTUNNUS_CHARACTERS;
    }
    return suomi_henkilotunnus_validate_n(value, strlen(value));
}

suomi_henkilotunnus_result suomi_henkilotunnus_validate_n(const char *value, size_t length) {
    if (value == NULL) {
        return SUOMI_HENKILOTUNNUS_CHARACTERS;
    }
    /* Separators are removed first, then the identifier's own rules run on what remains. */
    char buf[COMPACT_STACK_BUFFER];
    size_t n;
    char *s = compact_view(value, length, buf, sizeof buf, &n);
    if (s == NULL) {
        /* Only a compact form of COMPACT_STACK_BUFFER bytes or more reaches the heap, and no
         * identifier is that long. */
        return SUOMI_HENKILOTUNNUS_LENGTH;
    }
    suomi_henkilotunnus_result result = validate_compact(s, n);
    if (s != buf) {
        free(s);
    }
    return result;
}

bool suomi_henkilotunnus_is_valid(const char *value) {
    return suomi_henkilotunnus_validate(value) == SUOMI_HENKILOTUNNUS_OK;
}

bool suomi_henkilotunnus_is_valid_n(const char *value, size_t length) {
    return suomi_henkilotunnus_validate_n(value, length) == SUOMI_HENKILOTUNNUS_OK;
}

size_t suomi_henkilotunnus_compact(const char *value, char *out, size_t out_size) {
    return suomi_henkilotunnus_compact_n(value, value == NULL ? 0 : strlen(value), out, out_size);
}

size_t suomi_henkilotunnus_compact_n(const char *value, size_t length, char *out, size_t out_size) {
    if (out == NULL) {
        out_size = 0;
    }
    size_t n = value == NULL ? 0 : compact_unchecked(value, length, out, out_size);
    if (out_size > 0) {
        out[n < out_size ? n : out_size - 1] = '\0';
    }
    return n;
}

suomi_henkilotunnus_result suomi_henkilotunnus_parse(const char *value, suomi_henkilotunnus_value *out) {
    if (out == NULL) {
        return SUOMI_HENKILOTUNNUS_CHARACTERS;
    }
    out->compact[0] = '\0';
    suomi_henkilotunnus_result result = suomi_henkilotunnus_validate(value);
    if (result != SUOMI_HENKILOTUNNUS_OK) {
        return result;
    }
    if (suomi_henkilotunnus_compact(value, out->compact, sizeof out->compact) >= sizeof out->compact) {
        /* Unreachable: no valid compact form is that long. */
        out->compact[0] = '\0';
        return SUOMI_HENKILOTUNNUS_LENGTH;
    }
    return SUOMI_HENKILOTUNNUS_OK;
}

const char *suomi_henkilotunnus_describe(suomi_henkilotunnus_result result) {
    switch (result) {
    case SUOMI_HENKILOTUNNUS_OK:
        return "valid";
    case SUOMI_HENKILOTUNNUS_CHARACTERS:
        return "characters that cannot appear in this identifier";
    case SUOMI_HENKILOTUNNUS_LENGTH:
        return "the wrong number of characters";
    case SUOMI_HENKILOTUNNUS_CHECKSUM:
        return "the check digit or check letter does not match";
    case SUOMI_HENKILOTUNNUS_DATE:
        return "an embedded date that is not a real calendar date";
    case SUOMI_HENKILOTUNNUS_STRUCTURE:
        return "a structural rule of the scheme is broken";
    }
    return "unknown result";
}
