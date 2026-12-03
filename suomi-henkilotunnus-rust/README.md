# suomi-henkilotunnus

Validate the **Personal Identity Code (HETU)** of **Finland** — Henkilötunnus (HETU) (Suomi) — in Rust.

- No dependencies, no `unsafe`, no panics, no allocation beyond the compact string.
- One function to check a value, one newtype to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).

## Introduction

Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+ for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males and even for females; for people born in Finland the range is 002–899), and Q is the check character (a digit or letter from a defined alphabet). Example: 311280-888Y.

**Where to find it:** Finnish ID card, passport, residence permit, driving licence, and the Suomi.fi portal.

| | |
|---|---|
| Country | Finland (Suomi), ISO 3166 code `FI` |
| Identifier | Personal Identity Code (HETU) |
| Native name | Henkilötunnus (HETU) |
| Check digit | yes, verified by this crate |

People mistype identifiers. A check digit, where the scheme has one, catches most single-digit
mistakes and swapped neighbours; format and date rules catch much of the rest. Validating at
the point of entry turns a silent data-quality problem into an immediate, specific message.

Validation is not verification. A valid value is well formed; only the issuing authority can say
whether it was issued, and to whom.

## Installation

```toml
[dependencies]
suomi-henkilotunnus = "0.1.0"
```

The minimum supported Rust version is 1.100.

## Quick start

```rust
use suomi_henkilotunnus::{is_valid, validate, Error};

// A well-formed value passes.
assert_eq!(validate("131052-308T"), Ok(()));
assert!(is_valid("131052-308T"));

// A malformed value fails with the rule it broke.
assert_eq!(validate("§31052-308T"), Err(Error::Characters));
```

## Tutorial

### 1. Validate what the user typed

`validate` accepts the value as typed and checks its `compact` form: the identifier as the validator reads it: separators removed (removes spaces only, because "-" is a century sign); nothing else is touched.

```rust
use suomi_henkilotunnus::validate;

let typed = "131052-308T";
if validate(typed).is_ok() {
    // Accept the value.
}
```

### 2. Tell the user what is wrong

Each `Error` variant names one rule, so a form can show a specific message. Match on it to
write messages in your own words and language.

```rust
use suomi_henkilotunnus::{validate, Error};

fn message(error: Error) -> &'static str {
    match error {
        Error::Characters => "This number contains characters that are not allowed.",
        Error::Length => "This number has the wrong number of characters.",
        Error::Checksum => "This number looks mistyped: its check digit does not match.",
        Error::Date => "The date of birth in this number is not a real date.",
        Error::Structure => "This number does not follow the issuing rules.",
    }
}

let error = validate("§31052-308T").unwrap_err();
assert_eq!(message(error), "This number contains characters that are not allowed.");
```

`Error` also implements `Display` and `std::error::Error`, so it works with `?` and with error
reporting crates. It never contains any part of the input, so it is safe to log.

### 3. Keep the validated value

`SuomiHenkilotunnus` holds a value that has passed `validate`, in compact form. Pass it around instead
of a `String`, and the type system remembers that the value was checked.

```rust
use suomi_henkilotunnus::SuomiHenkilotunnus;

fn record(id: &SuomiHenkilotunnus) -> String {
    format!("stored {} characters", id.as_str().len())
}

let id: SuomiHenkilotunnus = "131052-308T".parse().unwrap();
assert_eq!(id.as_str(), "131052-308T");
println!("{}", record(&id));
```

`SuomiHenkilotunnus` implements `FromStr`, `TryFrom<&str>`, `Display`, `AsRef<str>`, `Clone`, `Eq`,
`Ord` and `Hash`. Equality uses the compact form, so different spellings of one identifier
compare equal.

### 4. Normalize before storing

`compact` gives the form to store and compare: the identifier as the validator reads it: separators removed (removes spaces only, because "-" is a century sign); nothing else is touched.

```rust
use suomi_henkilotunnus::compact;

assert_eq!(compact("131052-308T"), "131052-308T");
```

### 5. Check many values at once

```rust
use suomi_henkilotunnus::{is_valid, validate};

let inputs = ["131052-308T", "§31052-308T", ""];
let accepted: Vec<&str> = inputs.into_iter().filter(|value| is_valid(value)).collect();
assert_eq!(accepted, ["131052-308T"]);

let problems: Vec<String> = inputs
    .into_iter()
    .filter_map(|value| validate(value).err())
    .map(|error| error.to_string())
    .collect();
assert_eq!(problems.len(), 2);
```

## Examples

Every row below is a test in this crate.

| Input | Result |
|---|---|
| `131052-308T` | `Ok(())` |
| `131052-308U` | `Err(Error::Checksum)` |
| `311152-308T` | `Err(Error::Date)` |
| `131052-001T` | `Err(Error::Structure)` |
| `131052-308` | `Err(Error::Length)` |
| `131052x308T` | `Err(Error::Characters)` |
| `131052-308t` | `Err(Error::Characters)` |
| `311280-888Y` | `Ok(())` |
| `131052+308T` | `Ok(())` |
| `131052U308T` | `Ok(())` |
| `290200A002C` | `Ok(())` |
| `290200+002C` | `Err(Error::Date)` |
| `131052-001B` | `Err(Error::Structure)` |
| `131052-900T` | `Err(Error::Structure)` |
| `131052-308A` | `Err(Error::Checksum)` |
| `§31052-308T` | `Err(Error::Characters)` |

```rust
use suomi_henkilotunnus::{validate, Error};

assert_eq!(validate("131052-308T"), Ok(()));
assert_eq!(validate("131052-308U"), Err(Error::Checksum));
assert_eq!(validate("311152-308T"), Err(Error::Date));
assert_eq!(validate("131052-001T"), Err(Error::Structure));
assert_eq!(validate("131052-308"), Err(Error::Length));
assert_eq!(validate("131052x308T"), Err(Error::Characters));
assert_eq!(validate("131052-308t"), Err(Error::Characters));
assert_eq!(validate("311280-888Y"), Ok(()));
assert_eq!(validate("131052+308T"), Ok(()));
assert_eq!(validate("131052U308T"), Ok(()));
assert_eq!(validate("290200A002C"), Ok(()));
assert_eq!(validate("290200+002C"), Err(Error::Date));
assert_eq!(validate("131052-001B"), Err(Error::Structure));
assert_eq!(validate("131052-900T"), Err(Error::Structure));
assert_eq!(validate("131052-308A"), Err(Error::Checksum));
assert_eq!(validate("§31052-308T"), Err(Error::Characters));
```

## Format

11 characters in the format DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+, -, or A), ZZZ is an individual number (odd male, even female), Q is the checksum.

## Validation rules

DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is re-cased.

The rules run in order, and the first one broken is reported:

| Variant | Meaning for this identifier | Example input |
|---|---|---|
| `Error::Characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `131052x308T` |
| `Error::Length` | too few or too many characters once separators are removed | `131052-308` |
| `Error::Date` | the embedded date of birth is not a real calendar date | `311152-308T` |
| `Error::Structure` | a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued | `131052-001T` |
| `Error::Checksum` | the check digit or check letter does not match the rest of the number, which usually means a typing mistake | `131052-308U` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `validate(&str) -> Result<(), Error>` | Check a value; on failure, name the rule it broke. |
| `is_valid(&str) -> bool` | Check a value when only yes or no matters. |
| `compact(&str) -> String` | The normalized form that is validated and stored. |
| `SuomiHenkilotunnus` | A validated value: `parse`, `as_str`, `into_string`, `FromStr`, `TryFrom<&str>`, `Display`, `AsRef<str>`. |
| `Error` | `Characters`, `Length`, `Checksum`, `Date`, `Structure`; `Display` and `std::error::Error`. |

Full documentation is in the rustdoc: `cargo doc --open`.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the rustdoc and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** `validate` returns for every `&str`, including empty strings and any Unicode; it
  never panics. A test feeds it multi-byte characters at every position.
- **Standalone.** The crate has no dependencies and shares no code with the other identifier
  crates in its family: it carries its own copy of every helper it uses.
- **Strict lints.** `unsafe` is forbidden; missing documentation and every Clippy pedantic lint
  are errors.

## Privacy and security

A national identifier is personal data, and in many countries a sensitive one. Validate it where
it is entered; store it only where it is needed; keep it out of logs, URLs, analytics and error
messages. This crate never logs, stores or transmits anything, and its errors carry no part of
the input.

## Limitations

- A valid value is well formed, not necessarily issued, current or belonging to the person who
  presents it. Only the issuing authority can confirm that.
- Only published rules are applied. The check digit is verified.
- Rules follow the scheme as documented in the references below; issuing practice can change.

## Development

```sh
cargo test                        # unit tests, doctests and the README examples
cargo clippy --all-targets        # pedantic lints are denied
cargo doc --no-deps --open
```

## References

- [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))
- [Specification](spec/index.md)
- Lily Design System `suomi-henkilotunnus-input` and `suomi-henkilotunnus-view` components, whose documented format
  and validator this crate follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
