---
title: "Algorithm: Personal Identity Code (HETU) (Finland)"
identifier: suomi-henkilotunnus
version: 0.1.0
status: accepted
---

# Algorithm: Personal Identity Code (HETU) (Finland)

This document defines `validate` and `compact` exactly. It is written from the reference
implementation, the Rust crate [`suomi-henkilotunnus`](https://github.com/publicprojects-io/suomi-henkilotunnus/tree/main/implementations/rust) (validator `suomi-henkilotunnus`), and
its comments; an implementation that follows it gives the same result as the Rust crate for every
input ([REQ-11](requirements.md#req-11)).

## Conventions

- Strings are sequences of characters (Unicode scalar values). `len(s)` is the number of
  **bytes** of the UTF-8 encoding of `s`; once a step has established that `s` is all ASCII,
  bytes and characters coincide. Where a length is measured before the ASCII check, the steps
  say so.
- Positions are 0-based. `s[i]` is the character at position `i`; `s[a..b]` is the characters
  at positions `a` to `b - 1`; `s[a..]` runs to the end.
- `report K` stops and returns the error kind `K`; `accept` stops and returns success. `x mod n`
  is the non-negative remainder. Integer arithmetic is exact unless a step says otherwise.
- `code(c)` is the code point of a character; `utf8(s)` is the sequence of bytes of the UTF-8
  encoding of `s`. Character tests are ASCII-only: a digit is `0`-`9`,
  an upper-case letter is `A`-`Z`, and no other Unicode digit or letter qualifies.
- Helpers called by name are defined in [Helpers](#helpers) at the end.

## Overview

```text
function validate(value):
    return validate_compact(compact(value))

function is_valid(value):
    return validate(value) is success
```

Normalization: This identifier has its own normalization, defined in [Custom normalization](#custom-normalization) below.

Summary of the rules: DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is re-cased.

The error kinds this identifier can report, in the order its rules first reach them:

1. `Characters`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
2. `Length`: too few or too many characters once separators are removed.
3. `Date`: the embedded date of birth is not a real calendar date.
4. `Structure`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
5. `Checksum`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.

## Steps

The input `s` is the compact form of the value as produced by the custom normalization below
(see also [Normalization](format.md#normalization)).

1. **Shape.** All of the following must hold: `s` is entirely ASCII; `len(s)` is 11;
   `s[0..6]` are digits (`is_digits`); `s[6]` is `+`, `-`, `A` to `F` or `U` to `Y`; `s[7..10]`
   are digits; `s[10]` is a digit or an upper-case letter. If any fails, report `Characters`
   when `s` has exactly 11 characters (Unicode scalar values, not bytes), otherwise report
   `Length`.
2. **Century.** From `s[6]`: `+` gives 1800, `A` to `F` give 2000, `-` and `U` to `Y` give 1900.
3. **Date.** `is_calendar_date(century + field(s[4..6]), field(s[2..4]), field(s[0..2]))`
   (year, month, day from DDMMYY) must hold, else report `Date`.
4. **Individual number.** `serial = field(s[7..10])` must be 2 to 899, else report
   `Structure`.
5. **Check character.** `n = number(s[0..6] + s[7..10])` (the nine digits DDMMYYZZZ, the
   century sign left out). The character at index `n mod 31` of
   `0123456789ABCDEFHJKLMNPRSTUVWXY` must equal `s[10]`, else report `Checksum`.
6. Accept.

## Pseudocode

```text
function validate_compact(s):
    shape = is_ascii(s)
            and len(s) == 11
            and is_digits(s[0..6])
            and s[6] in "+-ABCDEFUVWXY"
            and is_digits(s[7..10])
            and (s[10] is an ASCII digit or s[10] is in "A".."Z")
    if not shape:
        if char_count(s) == 11:
            report Characters                                  # Characters
        report Length                                          # Length
    if s[6] == "+": century = 1800
    else if s[6] in "ABCDEF": century = 2000
    else: century = 1900
    if not is_calendar_date(century + field(s[4..6]), field(s[2..4]), field(s[0..2])):
        report Date                                            # Date
    serial = field(s[7..10])
    if not (2 <= serial <= 899):
        report Structure                                       # Structure
    n = number(s[0..6] + s[7..10])
    table = "0123456789ABCDEFHJKLMNPRSTUVWXY"
    if table[n mod 31] != s[10]:
        report Checksum                                        # Checksum
    accept
```

`char_count(s)` is the number of characters (Unicode scalar values) of `s`, not bytes.

## Custom normalization

`compact(value)` replaces the default rule: it removes every space and nothing else. `-` and
`+` are century signs and stay; dots and slashes are not removed; letters are not re-cased.

```text
function compact(value):
    return value with every " " removed
```

## Notes

- Which error a malformed value gets depends only on its character count: 11 characters with
  anything wrong (a non-ASCII character such as `é`, a lower-case check letter, a letter in the
  date, a bad century sign) is `Characters`; any other count is `Length`, even when the
  characters are also wrong. The empty string is `Length`.
- The date is checked before the individual number, so a value with both an impossible date
  and serial `000` is `Date`.
- Individual numbers 000, 001 and 900-999 are `Structure`.
- The check table has 31 characters: the digits and A-Y without G, I, O, Q and Z. Index:
  0-9 are `0`-`9`, 10 `A`, 11 `B`, 12 `C`, 13 `D`, 14 `E`, 15 `F`, 16 `H`, 17 `J`, 18 `K`,
  19 `L`, 20 `M`, 21 `N`, 22 `P`, 23 `R`, 24 `S`, 25 `T`, 26 `U`, 27 `V`, 28 `W`, 29 `X`,
  30 `Y`.

## Helpers

The shared helpers this algorithm uses, with the same names and meaning as in the reference
implementation.

### is_digits

`is_digits(s) -> boolean`

True when `s` is non-empty and every character is an ASCII digit `0`-`9`.

```text
function is_digits(s):
    return len(s) > 0 and every character of s is in '0'..'9'
```

### number

`number(s) -> unsigned 64-bit integer`

The decimal value of an all-digit string. The computation saturates: a value above
2^64 - 1 (18446744073709551615) gives 2^64 - 1 instead of overflowing. Each byte `b` contributes
`(b - 48) mod 256`, as in `digits_of`; for an all-digit string that is its digit value.

```text
function number(s):
    n = 0
    for each byte b of utf8(s):
        n = min(n * 10, 2^64 - 1)                     # saturating multiply
        n = min(n + (b - 48) mod 256, 2^64 - 1)       # saturating add
    return n
```

### field

`field(s) -> unsigned 32-bit integer`

The decimal value of a short all-digit field (a day, a month, a year): `number(s)`, or
2^32 - 1 (4294967295) when that does not fit in 32 bits.

```text
function field(s):
    n = number(s)
    return n if n <= 2^32 - 1 else 2^32 - 1
```

### is_calendar_date

`is_calendar_date(year, month, day) -> boolean`

True when `year` (a full year, such as 1985), `month` (1 to 12) and `day` name a real day of
the proleptic Gregorian calendar: a year is a leap year when divisible by 4 and not by 100, or
divisible by 400. A month outside 1 to 12 is false; a day of 0 is false.

```text
function is_calendar_date(year, month, day):
    leap = (year mod 4 == 0 and year mod 100 != 0) or year mod 400 == 0
    if month in {1, 3, 5, 7, 8, 10, 12}: last = 31
    else if month in {4, 6, 9, 11}: last = 30
    else if month == 2: last = 29 if leap else 28
    else: return false
    return 1 <= day <= last
```

## Source

The reference implementation is section `suomi-henkilotunnus` of `generator/defs/suomi-henkilotunnus/defs/rust.rs` in the Rust
generator, emitted as the crate [`suomi-henkilotunnus`](https://github.com/publicprojects-io/suomi-henkilotunnus/tree/main/implementations/rust).
