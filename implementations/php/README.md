# suomi-henkilotunnus-with-php

Validate the **Personal Identity Code (HETU)** of **Finland** — Henkilötunnus (HETU) (Suomi) — in PHP.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The PHP twin of the Rust crate [`suomi-henkilotunnus`](https://github.com/publicprojects-io/suomi-henkilotunnus/tree/main/implementations/rust): same rules, same results.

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
composer require publicprojects/suomi-henkilotunnus-with-php
```

The package needs PHP 8.1 or later and no extension beyond the core. Its namespace is `PublicProjects\SuomiHenkilotunnus`, so it can be used alongside the other identifier packages of this family.

## Quick start

```php
use PublicProjects\SuomiHenkilotunnus\SuomiHenkilotunnus;

// A well-formed value passes.
SuomiHenkilotunnus::validate('131052-308T'); // null
SuomiHenkilotunnus::isValid('131052-308T'); // true

// A malformed value fails with the rule it broke.
SuomiHenkilotunnus::validate('§31052-308T'); // ErrorKind::Characters
```

## Tutorial

### 1. Validate what the user typed

```php
use PublicProjects\SuomiHenkilotunnus\SuomiHenkilotunnus;

$typed = '131052-308T';
if (SuomiHenkilotunnus::validate($typed) === null) {
    // Accept the value.
    echo "accepted\n";
}

// Prints:
// accepted
```

### 2. Tell the user what is wrong

```php
use PublicProjects\SuomiHenkilotunnus\SuomiHenkilotunnus;
use PublicProjects\SuomiHenkilotunnus\ErrorKind;

$message = fn (ErrorKind $error): string => match ($error) {
    ErrorKind::Characters => 'This number contains characters that are not allowed.',
    ErrorKind::Length => 'This number has the wrong number of characters.',
    ErrorKind::Checksum => 'This number looks mistyped: its check digit does not match.',
    ErrorKind::Date => 'The date of birth in this number is not a real date.',
    ErrorKind::Structure => 'This number does not follow the issuing rules.',
};

$error = SuomiHenkilotunnus::validate('§31052-308T');
if ($error !== null) {
    echo $message($error), "\n";
}

// Prints:
// This number contains characters that are not allowed.
```

### 3. Keep the validated value

```php
use PublicProjects\SuomiHenkilotunnus\SuomiHenkilotunnus;

$id = SuomiHenkilotunnus::parse('131052-308T');
echo $id, "\n";
echo 'stored ', strlen($id->value()), " characters\n";

// Prints:
// 131052-308T
// stored 11 characters
```

### 4. Normalize before storing

```php
use PublicProjects\SuomiHenkilotunnus\SuomiHenkilotunnus;

echo SuomiHenkilotunnus::compact('131052-308T'), "\n";

// Prints:
// 131052-308T
```

### 5. Check many values at once

```php
use PublicProjects\SuomiHenkilotunnus\SuomiHenkilotunnus;

$inputs = ['131052-308T', '§31052-308T', ''];
$accepted = array_values(array_filter($inputs, SuomiHenkilotunnus::isValid(...)));
$problems = count($inputs) - count($accepted);
echo count($accepted), ' ', $problems, "\n";

// Prints:
// 1 2
```

### 6. Catch an invalid value

```php
use PublicProjects\SuomiHenkilotunnus\SuomiHenkilotunnus;
use PublicProjects\SuomiHenkilotunnus\IdentifierException;

try {
    SuomiHenkilotunnus::parse('§31052-308T');
} catch (IdentifierException $e) {
    echo $e->kind()->name, "\n";
    echo $e->getMessage(), "\n";
}
echo SuomiHenkilotunnus::tryParse('§31052-308T') === null ? 'null' : 'parsed', "\n";

// Prints:
// Characters
// characters that cannot appear in this identifier
// null
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `131052-308T` | `null` |
| `131052-308U` | `ErrorKind::Checksum` |
| `311152-308T` | `ErrorKind::Date` |
| `131052-001T` | `ErrorKind::Structure` |
| `131052-308` | `ErrorKind::Length` |
| `131052x308T` | `ErrorKind::Characters` |
| `131052-308t` | `ErrorKind::Characters` |
| `311280-888Y` | `null` |
| `131052+308T` | `null` |
| `131052U308T` | `null` |
| `290200A002C` | `null` |
| `290200+002C` | `ErrorKind::Date` |
| `131052-001B` | `ErrorKind::Structure` |
| `131052-900T` | `ErrorKind::Structure` |
| `131052-308A` | `ErrorKind::Checksum` |
| `§31052-308T` | `ErrorKind::Characters` |

## Format

11 characters in the format DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+, -, or A), ZZZ is an individual number (odd male, even female), Q is the checksum.

## Validation rules

DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is re-cased.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `ErrorKind::Characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `131052x308T` |
| `ErrorKind::Length` | too few or too many characters once separators are removed | `131052-308` |
| `ErrorKind::Date` | the embedded date of birth is not a real calendar date | `311152-308T` |
| `ErrorKind::Structure` | a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued | `131052-001T` |
| `ErrorKind::Checksum` | the check digit or check letter does not match the rest of the number, which usually means a typing mistake | `131052-308U` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `SuomiHenkilotunnus::validate(string $value): ?ErrorKind` | Check a value; on failure, name the rule it broke. |
| `SuomiHenkilotunnus::isValid(string $value): bool` | Check a value when only yes or no matters. |
| `SuomiHenkilotunnus::compact(string $value): string` | The normalized form that is validated and stored. |
| `SuomiHenkilotunnus` | A validated value: `parse` (throws), `tryParse` (returns `null`), `value`, `__toString`, `equals`, `jsonSerialize`. |
| `ErrorKind` | A string-backed enum: `Characters`, `Length`, `Checksum`, `Date`, `Structure`; `description()` gives a fixed description. |
| `IdentifierException` | Thrown by `parse`; `kind()` names the rule. Extends `InvalidArgumentException`. |

Every method takes a `string` under `declare(strict_types=1)`; a non-string is a `TypeError`, not invalid data. Full documentation is in the PHPDoc comments.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the PHPDoc and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** `declare(strict_types=1)` in every file; checked by PHPStan at its highest level; the class is final and immutable.
- **Bytes, like Rust.** PHP strings are bytes, as Rust's are, so the validator reads them byte by byte with ASCII-only tests; no `mbstring` needed.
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
composer install
vendor/bin/phpunit   # unit tests, worked examples and the README examples
```

## References

- [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))
- [Specification](spec/index.md)
- Lily Design System `suomi-henkilotunnus-input` and `suomi-henkilotunnus-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
