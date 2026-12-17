# Spec: Personal Identity Code (HETU) (Finland) — C

- **Package**: `suomi-henkilotunnus-with-c`
- **Source**: [`src/suomi_henkilotunnus.c`](../src/suomi_henkilotunnus.c)
- **Status**: implemented
- **Twin**: the Rust crate `suomi-henkilotunnus`, whose spec has the same rules and worked examples
- **Rules source**: Lily Design System `suomi-henkilotunnus` components and validator; [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))

This file is the contract for the package and the source of truth. Where the code, the
Doxygen comments, the README or the tests disagree with it, this file wins: fix the other file, or
change this spec on purpose and bring the others, and the Rust twin, into line in the same change.

## Identifier

| | |
|---|---|
| Country | Finland (Suomi) |
| ISO 3166 code | `FI` |
| Identifier | Personal Identity Code (HETU) |
| Native name | Henkilötunnus (HETU) |
| Check digit | yes |

Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+ for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males and even for females; for people born in Finland the range is 002–899), and Q is the check character (a digit or letter from a defined alphabet). Example: 311280-888Y.

Where a person finds it: Finnish ID card, passport, residence permit, driving licence, and the Suomi.fi portal.

## Format

11 characters in the format DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+, -, or A), ZZZ is an individual number (odd male, even female), Q is the checksum.

## Normalization

### `size_t suomi_henkilotunnus_compact(const char *value, char *out, size_t out_size)`

- The identifier as the validator reads it: separators removed (removes spaces only, because "-" is a century sign); nothing else is touched.
- Total over strings; `NULL` compacts to the empty string; returns the full length and writes at most `out_size` bytes, NUL included.
- Idempotent: `compact(compact(x)) == compact(x)`.

| Input | `compact` |
|---|---|
| `131052-308T` | `131052-308T` |

## Contract

### `suomi_henkilotunnus_result suomi_henkilotunnus_validate(const char *value)`

- Validates the compact form; therefore validating `x` and validating `compact(x)` agree.
- Rules: DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is re-cased.
- The rules are tried in this order and the first broken is returned:

1. `SUOMI_HENKILOTUNNUS_CHARACTERS`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
2. `SUOMI_HENKILOTUNNUS_LENGTH`: too few or too many characters once separators are removed.
3. `SUOMI_HENKILOTUNNUS_DATE`: the embedded date of birth is not a real calendar date.
4. `SUOMI_HENKILOTUNNUS_STRUCTURE`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
5. `SUOMI_HENKILOTUNNUS_CHECKSUM`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.

- Nothing is repaired: no trimming to length, padding, re-casing or guessing.
- `SUOMI_HENKILOTUNNUS_OK` means well formed, not issued.
- For every string, the result is the same as the Rust crate's `validate`
  (`Ok(())` ↔ `SUOMI_HENKILOTUNNUS_OK`, `Err(Error::K)` ↔ `SUOMI_HENKILOTUNNUS_K`).

- `suomi_henkilotunnus_validate` returns `SUOMI_HENKILOTUNNUS_OK` (zero) or exactly one of the five error kinds; `NULL` gives `SUOMI_HENKILOTUNNUS_CHARACTERS`.
- `suomi_henkilotunnus_is_valid(x)` is true exactly when `suomi_henkilotunnus_validate(x)` is `SUOMI_HENKILOTUNNUS_OK`.
- `suomi_henkilotunnus_compact(x, out, size)` returns the length of the compact form and, when `out` is not `NULL` and `size` is not zero, writes as much of it as fits followed by a NUL (as `snprintf` does); `out` may be `NULL` (then nothing is written).
- `suomi_henkilotunnus_parse(x, &v)` returns what `suomi_henkilotunnus_validate(x)` returns; on `SUOMI_HENKILOTUNNUS_OK`, `v.compact` holds the compact form, otherwise the empty string.
- `suomi_henkilotunnus_describe(k)` returns the fixed description of `k`, the same text as the Rust crate's `Display`.

### Error kinds

| Kind | Description | Reachable in this package |
|---|---|---|
| `SUOMI_HENKILOTUNNUS_CHARACTERS` | `characters that cannot appear in this identifier` | yes |
| `SUOMI_HENKILOTUNNUS_LENGTH` | `the wrong number of characters` | yes |
| `SUOMI_HENKILOTUNNUS_CHECKSUM` | `the check digit or check letter does not match` | yes |
| `SUOMI_HENKILOTUNNUS_DATE` | `an embedded date that is not a real calendar date` | yes |
| `SUOMI_HENKILOTUNNUS_STRUCTURE` | `a structural rule of the scheme is broken` | yes |

No error carries any part of the input.

## Worked examples

Each row is asserted by the package's tests, and by the Rust twin's.

| Input | Result |
|---|---|
| `131052-308T` | `SUOMI_HENKILOTUNNUS_OK` |
| `131052-308U` | `SUOMI_HENKILOTUNNUS_CHECKSUM` |
| `311152-308T` | `SUOMI_HENKILOTUNNUS_DATE` |
| `131052-001T` | `SUOMI_HENKILOTUNNUS_STRUCTURE` |
| `131052-308` | `SUOMI_HENKILOTUNNUS_LENGTH` |
| `131052x308T` | `SUOMI_HENKILOTUNNUS_CHARACTERS` |
| `131052-308t` | `SUOMI_HENKILOTUNNUS_CHARACTERS` |
| `311280-888Y` | `SUOMI_HENKILOTUNNUS_OK` |
| `131052+308T` | `SUOMI_HENKILOTUNNUS_OK` |
| `131052U308T` | `SUOMI_HENKILOTUNNUS_OK` |
| `290200A002C` | `SUOMI_HENKILOTUNNUS_OK` |
| `290200+002C` | `SUOMI_HENKILOTUNNUS_DATE` |
| `131052-001B` | `SUOMI_HENKILOTUNNUS_STRUCTURE` |
| `131052-900T` | `SUOMI_HENKILOTUNNUS_STRUCTURE` |
| `131052-308A` | `SUOMI_HENKILOTUNNUS_CHECKSUM` |
| `§31052-308T` | `SUOMI_HENKILOTUNNUS_CHARACTERS` |

## Invariants

- Pure: no I/O, no global state, no locale; the same input always gives the same result.
- Total: no string makes validation fail with anything other than an error kind, including empty
  strings, multi-byte characters at any position and strings of any length.
- No runtime dependencies, no code shared with other packages.
- Errors never echo the input.

## Out of scope

- Whether the identifier was issued, is current, or belongs to a particular person.
- Formatting an identifier for display with separators.
- Other identifiers issued by the same authority with a different shape.

## Change workflow

A change to a rule, a signature or an error condition updates, together and in the same change:

1. this file, and the Rust twin's spec;
2. the code in `src/suomi_henkilotunnus.c`, and the Rust twin's;
3. the Doxygen comments and the README;
4. the tests, including the worked examples table above.

## References

- [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))
- Lily Design System `suomi-henkilotunnus-input` and `suomi-henkilotunnus-view` component documentation.
