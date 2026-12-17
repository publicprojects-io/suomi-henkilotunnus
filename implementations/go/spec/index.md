# Spec: Personal Identity Code (HETU) (Finland) — Go

- **Package**: `github.com/publicprojects-io/suomi-henkilotunnus/implementations/go`
- **Source**: [`suomi_henkilotunnus.go`](../suomi_henkilotunnus.go)
- **Status**: implemented
- **Twin**: the Rust crate `suomi-henkilotunnus`, whose spec has the same rules and worked examples
- **Rules source**: Lily Design System `suomi-henkilotunnus` components and validator; [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))

This file is the contract for the package and the source of truth. Where the code, the
Go doc comments, the README or the tests disagree with it, this file wins: fix the other file, or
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

### `Compact(value string) string`

- The identifier as the validator reads it: separators removed (removes spaces only, because "-" is a century sign); nothing else is touched.
- Total over strings; never panics.
- Idempotent: `Compact(Compact(x)) == Compact(x)`.

| Input | `compact` |
|---|---|
| `131052-308T` | `131052-308T` |

## Contract

### `Validate(value string) error`

- Validates the compact form; therefore validating `x` and validating `compact(x)` agree.
- Rules: DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is re-cased.
- The rules are tried in this order and the first broken is returned:

1. `Characters`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
2. `Length`: too few or too many characters once separators are removed.
3. `Date`: the embedded date of birth is not a real calendar date.
4. `Structure`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
5. `Checksum`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.

- Nothing is repaired: no trimming to length, padding, re-casing or guessing.
- `nil` means well formed, not issued.
- For every string, the result is the same as the Rust crate's `validate`
  (`Ok(())` ↔ `nil`, `Err(Error::K)` ↔ the `ErrorKind` constant `K`).

- `Validate` returns either `nil` or an `ErrorKind` value.
- `IsValid(x)` is true exactly when `Validate(x)` is nil.
- `Parse(x)` returns the error `e` exactly when `Validate(x)` returns `e`; otherwise a `SuomiHenkilotunnus` holding `Compact(x)`.
- `SuomiHenkilotunnus.String()` and `MarshalText` give the compact form; `UnmarshalText` validates as `Parse` does; two values are `==` when their compact forms are equal.
- The zero `SuomiHenkilotunnus` holds an empty string and was never validated.

### Error kinds

| Kind | Description | Reachable in this package |
|---|---|---|
| `Characters` | `characters that cannot appear in this identifier` | yes |
| `Length` | `the wrong number of characters` | yes |
| `Checksum` | `the check digit or check letter does not match` | yes |
| `Date` | `an embedded date that is not a real calendar date` | yes |
| `Structure` | `a structural rule of the scheme is broken` | yes |

No error carries any part of the input.

## Worked examples

Each row is asserted by the package's tests, and by the Rust twin's.

| Input | Result |
|---|---|
| `131052-308T` | `nil` |
| `131052-308U` | `suomi_henkilotunnus.Checksum` |
| `311152-308T` | `suomi_henkilotunnus.Date` |
| `131052-001T` | `suomi_henkilotunnus.Structure` |
| `131052-308` | `suomi_henkilotunnus.Length` |
| `131052x308T` | `suomi_henkilotunnus.Characters` |
| `131052-308t` | `suomi_henkilotunnus.Characters` |
| `311280-888Y` | `nil` |
| `131052+308T` | `nil` |
| `131052U308T` | `nil` |
| `290200A002C` | `nil` |
| `290200+002C` | `suomi_henkilotunnus.Date` |
| `131052-001B` | `suomi_henkilotunnus.Structure` |
| `131052-900T` | `suomi_henkilotunnus.Structure` |
| `131052-308A` | `suomi_henkilotunnus.Checksum` |
| `§31052-308T` | `suomi_henkilotunnus.Characters` |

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
2. the code in `suomi_henkilotunnus.go`, and the Rust twin's;
3. the Go doc comments and the README;
4. the tests, including the worked examples table above.

## References

- [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))
- Lily Design System `suomi-henkilotunnus-input` and `suomi-henkilotunnus-view` component documentation.
