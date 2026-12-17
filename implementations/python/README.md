# suomi-henkilotunnus-with-python

Validate the **Personal Identity Code (HETU)** of **Finland** — Henkilötunnus (HETU) (Suomi) — in Python.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Python twin of the Rust crate [`suomi-henkilotunnus`](https://github.com/publicprojects-io/suomi-henkilotunnus/tree/main/implementations/rust): same rules, same results.

## Introduction

Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+ for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males and even for females; for people born in Finland the range is 002–899), and Q is the check character (a digit or letter from a defined alphabet). Example: 311280-888Y.

**Where to find it:** Finnish ID card, passport, residence permit, driving licence, and the Suomi.fi portal.

| | |
|---|---|
| Country | Finland (Suomi), ISO 3166 code `FI` |
| Identifier | Personal Identity Code (HETU) |
| Native name | Henkilötunnus (HETU) |
| Check digit | yes, verified by this package |

People mistype identifiers. A check digit, where the scheme has one, catches most single-digit
mistakes and swapped neighbours; format and date rules catch much of the rest. Validating at
the point of entry turns a silent data-quality problem into an immediate, specific message.

Validation is not verification. A valid value is well formed; only the issuing authority can say
whether it was issued, and to whom.

## Installation

```sh
pip install publicprojects-suomi-henkilotunnus
```

The package needs Python 3.10 or later and has no dependencies. Import it as `publicprojects_suomi_henkilotunnus`; it ships type information (`py.typed`), so mypy and other type checkers see its full API.

## Quick start

```python
from publicprojects_suomi_henkilotunnus import ErrorKind, is_valid, validate

# A well-formed value passes.
validate("131052-308T")  # None
is_valid("131052-308T")  # True

# A malformed value fails with the rule it broke.
validate("§31052-308T") is ErrorKind.CHARACTERS  # True
```

## Tutorial

### 1. Validate what the user typed

```python
from publicprojects_suomi_henkilotunnus import is_valid, validate

typed = "131052-308T"
if validate(typed) is None:
    # Accept the value.
    pass
assert is_valid(typed)
```

### 2. Tell the user what is wrong

```python
from publicprojects_suomi_henkilotunnus import ErrorKind, validate

messages = {
    ErrorKind.CHARACTERS: "This number contains characters that are not allowed.",
    ErrorKind.LENGTH: "This number has the wrong number of characters.",
    ErrorKind.CHECKSUM: "This number looks mistyped: its check digit does not match.",
    ErrorKind.DATE: "The date of birth in this number is not a real date.",
    ErrorKind.STRUCTURE: "This number does not follow the issuing rules.",
}

error = validate("§31052-308T")
assert error is not None
assert messages[error] == "This number contains characters that are not allowed."
```

### 3. Keep the validated value

```python
from publicprojects_suomi_henkilotunnus import SuomiHenkilotunnus

number = SuomiHenkilotunnus.parse("131052-308T")
assert number.value == "131052-308T"
assert str(number) == "131052-308T"
assert f"stored {len(number.value)} characters" == "stored 11 characters"
```

### 4. Normalize before storing

```python
from publicprojects_suomi_henkilotunnus import compact

assert compact("131052-308T") == "131052-308T"
```

### 5. Check many values at once

```python
from publicprojects_suomi_henkilotunnus import is_valid, validate

inputs = ["131052-308T", "§31052-308T", ""]
accepted = [value for value in inputs if is_valid(value)]
assert accepted == ["131052-308T"]

problems = sum(1 for value in inputs if validate(value) is not None)
assert problems == 2
```

### 6. Catch an invalid value

```python
from publicprojects_suomi_henkilotunnus import ErrorKind, IdentifierError, SuomiHenkilotunnus

try:
    SuomiHenkilotunnus.parse("§31052-308T")
except IdentifierError as error:
    assert error.kind is ErrorKind.CHARACTERS
    assert str(error) == ErrorKind.CHARACTERS.description
else:
    raise AssertionError("expected IdentifierError")

assert SuomiHenkilotunnus.try_parse("§31052-308T") is None
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `131052-308T` | `None` |
| `131052-308U` | `ErrorKind.CHECKSUM` |
| `311152-308T` | `ErrorKind.DATE` |
| `131052-001T` | `ErrorKind.STRUCTURE` |
| `131052-308` | `ErrorKind.LENGTH` |
| `131052x308T` | `ErrorKind.CHARACTERS` |
| `131052-308t` | `ErrorKind.CHARACTERS` |
| `311280-888Y` | `None` |
| `131052+308T` | `None` |
| `131052U308T` | `None` |
| `290200A002C` | `None` |
| `290200+002C` | `ErrorKind.DATE` |
| `131052-001B` | `ErrorKind.STRUCTURE` |
| `131052-900T` | `ErrorKind.STRUCTURE` |
| `131052-308A` | `ErrorKind.CHECKSUM` |
| `§31052-308T` | `ErrorKind.CHARACTERS` |

## Format

11 characters in the format DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+, -, or A), ZZZ is an individual number (odd male, even female), Q is the checksum.

## Validation rules

DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is re-cased.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `ErrorKind.CHARACTERS` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `131052x308T` |
| `ErrorKind.LENGTH` | too few or too many characters once separators are removed | `131052-308` |
| `ErrorKind.DATE` | the embedded date of birth is not a real calendar date | `311152-308T` |
| `ErrorKind.STRUCTURE` | a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued | `131052-001T` |
| `ErrorKind.CHECKSUM` | the check digit or check letter does not match the rest of the number, which usually means a typing mistake | `131052-308U` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `validate(value: str) -> ErrorKind | None` | Check a value; on failure, name the rule it broke. |
| `is_valid(value: str) -> bool` | Check a value when only yes or no matters. |
| `compact(value: str) -> str` | The normalized form that is validated and stored. |
| `SuomiHenkilotunnus` | A validated, immutable value: `SuomiHenkilotunnus(value)` or `SuomiHenkilotunnus.parse(value)` (raise `IdentifierError`), `SuomiHenkilotunnus.try_parse(value)` (returns `None`), `.value`, `str()`; equality, hashing and ordering use the compact form. |
| `ErrorKind` | Enum `CHARACTERS`, `LENGTH`, `CHECKSUM`, `DATE`, `STRUCTURE`; `.description` gives a fixed description. |
| `IdentifierError` | Raised by `parse`; `.kind` names the rule. Subclass of `ValueError`. |

A value that is not a `str` is a programming error, not invalid data: every function raises `TypeError` for it. Full documentation is in the docstrings (`help(publicprojects_suomi_henkilotunnus)`).

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the docstrings and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Fully typed (`mypy --strict`), `ruff` clean; ASCII-only character tests (never `str.isdigit`, which accepts other scripts), as the Rust crate's byte tests.
- **Same as Rust.** Results match the Rust crate `suomi-henkilotunnus` for every input.

## Privacy and security

A national identifier is personal data, and in many countries a sensitive one. Validate it where
it is entered; store it only where it is needed; keep it out of logs, URLs, analytics and error
messages. This package never logs, stores or transmits anything, and its errors carry no part
of the input.

## Limitations

- A valid value is well formed, not necessarily issued, current or belonging to the person who
  presents it. Only the issuing authority can confirm that.
- Only published rules are applied. The check digit is verified.
- Rules follow the scheme as documented in the references below; issuing practice can change.

## Development

```sh
pytest                  # unit tests, worked examples and the README examples
mypy                    # strict type check of src and tests
ruff check && ruff format --check
```

## References

- [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))
- [Specification](spec/index.md)
- Lily Design System `suomi-henkilotunnus-input` and `suomi-henkilotunnus-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
