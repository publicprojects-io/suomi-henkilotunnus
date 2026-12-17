# suomi-henkilotunnus-with-ruby

Validate the **Personal Identity Code (HETU)** of **Finland** — Henkilötunnus (HETU) (Suomi) — in Ruby.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Ruby twin of the Rust crate [`suomi-henkilotunnus`](https://github.com/publicprojects-io/suomi-henkilotunnus/tree/main/implementations/rust): same rules, same results.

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
gem install publicprojects-suomi-henkilotunnus
```

Or in a Gemfile:

```ruby
gem "publicprojects-suomi-henkilotunnus"
```

The gem needs Ruby 3.0 or later and has no dependencies. Load it with `require "publicprojects/suomi_henkilotunnus"`; everything lives in the module `PublicProjects::SuomiHenkilotunnus`, so gems of this family can be loaded together.

## Quick start

```ruby
require "publicprojects/suomi_henkilotunnus"

# A well-formed value passes.
PublicProjects::SuomiHenkilotunnus.validate("131052-308T") # => nil
PublicProjects::SuomiHenkilotunnus.valid?("131052-308T") # => true

# A malformed value fails with the rule it broke.
PublicProjects::SuomiHenkilotunnus.validate("§31052-308T") # => :characters
```

## Tutorial

### 1. Validate what the user typed

```ruby
require "publicprojects/suomi_henkilotunnus"

typed = "131052-308T"
PublicProjects::SuomiHenkilotunnus.validate(typed) # => nil
PublicProjects::SuomiHenkilotunnus.valid?(typed) # => true
```

### 2. Tell the user what is wrong

```ruby
require "publicprojects/suomi_henkilotunnus"

messages = {
  characters: "This number contains characters that are not allowed.",
  length: "This number has the wrong number of characters.",
  checksum: "This number looks mistyped: its check digit does not match.",
  date: "The date of birth in this number is not a real date.",
  structure: "This number does not follow the issuing rules."
}

error = PublicProjects::SuomiHenkilotunnus.validate("§31052-308T")
error # => :characters
messages.fetch(error) # => "This number contains characters that are not allowed."
```

### 3. Keep the validated value

```ruby
require "publicprojects/suomi_henkilotunnus"

number = PublicProjects::SuomiHenkilotunnus::Identifier.parse("131052-308T")
number.value # => "131052-308T"
number.to_s # => "131052-308T"
"stored #{number.value.length} characters" # => "stored 11 characters"
```

### 4. Normalize before storing

```ruby
require "publicprojects/suomi_henkilotunnus"

PublicProjects::SuomiHenkilotunnus.compact("131052-308T") # => "131052-308T"
```

### 5. Check many values at once

```ruby
require "publicprojects/suomi_henkilotunnus"

inputs = ["131052-308T", "§31052-308T", ""]
inputs.select { |value| PublicProjects::SuomiHenkilotunnus.valid?(value) } # => ["131052-308T"]
inputs.count { |value| PublicProjects::SuomiHenkilotunnus.validate(value) } # => 2
```

### 6. Catch an invalid value

```ruby
require "publicprojects/suomi_henkilotunnus"

error =
  begin
    PublicProjects::SuomiHenkilotunnus::Identifier.parse("§31052-308T")
  rescue PublicProjects::SuomiHenkilotunnus::Error => e
    e
  end
error.kind # => :characters
error.message # => "characters that cannot appear in this identifier"
PublicProjects::SuomiHenkilotunnus.describe(:characters) # => "characters that cannot appear in this identifier"

PublicProjects::SuomiHenkilotunnus::Identifier.try_parse("§31052-308T") # => nil
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `131052-308T` | `nil` |
| `131052-308U` | `:checksum` |
| `311152-308T` | `:date` |
| `131052-001T` | `:structure` |
| `131052-308` | `:length` |
| `131052x308T` | `:characters` |
| `131052-308t` | `:characters` |
| `311280-888Y` | `nil` |
| `131052+308T` | `nil` |
| `131052U308T` | `nil` |
| `290200A002C` | `nil` |
| `290200+002C` | `:date` |
| `131052-001B` | `:structure` |
| `131052-900T` | `:structure` |
| `131052-308A` | `:checksum` |
| `§31052-308T` | `:characters` |

## Format

11 characters in the format DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+, -, or A), ZZZ is an individual number (odd male, even female), Q is the checksum.

## Validation rules

DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is re-cased.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `:characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `131052x308T` |
| `:length` | too few or too many characters once separators are removed | `131052-308` |
| `:date` | the embedded date of birth is not a real calendar date | `311152-308T` |
| `:structure` | a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued | `131052-001T` |
| `:checksum` | the check digit or check letter does not match the rest of the number, which usually means a typing mistake | `131052-308U` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `PublicProjects::SuomiHenkilotunnus.validate(value) -> Symbol or nil` | Check a value; on failure, name the rule it broke. |
| `PublicProjects::SuomiHenkilotunnus.valid?(value) -> true or false` | Check a value when only yes or no matters. |
| `PublicProjects::SuomiHenkilotunnus.compact(value) -> String` | The normalized form that is validated and stored. |
| `PublicProjects::SuomiHenkilotunnus.describe(kind) -> String` | A fixed description of an error kind. |
| `PublicProjects::SuomiHenkilotunnus::Identifier` | A validated, frozen value: `.parse(value)` or `.new(value)` (raise `Error`), `.try_parse(value)` (returns `nil`), `#value`, `#to_s`; `==`, `eql?`, `hash` and `<=>` use the compact form. |
| `PublicProjects::SuomiHenkilotunnus::Error` | Raised by `parse`; `#kind` names the rule (`:characters`, `:length`, `:checksum`, `:date`, `:structure`). Subclass of `ArgumentError`. |
| `PublicProjects::SuomiHenkilotunnus::KINDS` | The five error kinds, in order. |

A value that is not a `String` is a programming error, not invalid data: every function raises `TypeError` for it. Input is read as UTF-8: a string in another encoding is converted, and invalid bytes never raise (they are reported as `:characters` like any other character outside the scheme). Full documentation is in the YARD comments (`yard doc`).

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the YARD documentation comments and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Warning-free under `ruby -w`; frozen string literals; ASCII-only character tests (explicit ranges such as `[0-9]`, never `[[:digit:]]`, which accepts other scripts), as the Rust crate's byte tests.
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
rake test               # unit tests, worked examples and the README examples
ruby -wc lib/**/*.rb     # syntax and warnings
gem build *.gemspec
```

## References

- [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))
- [Specification](spec/index.md)
- Lily Design System `suomi-henkilotunnus-input` and `suomi-henkilotunnus-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
