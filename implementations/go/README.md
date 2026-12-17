# suomi-henkilotunnus-with-go

Validate the **Personal Identity Code (HETU)** of **Finland** — Henkilötunnus (HETU) (Suomi) — in Go.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Go twin of the Rust crate [`suomi-henkilotunnus`](https://github.com/publicprojects-io/suomi-henkilotunnus/tree/main/implementations/rust): same rules, same results.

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
go get github.com/publicprojects-io/suomi-henkilotunnus/implementations/go
```

The module needs Go 1.22 or later. Import it as `suomi_henkilotunnus "github.com/publicprojects-io/suomi-henkilotunnus/implementations/go"`.

## Quick start

```go
// A well-formed value passes.
suomi_henkilotunnus.Validate("131052-308T") // nil
suomi_henkilotunnus.IsValid("131052-308T") // true

// A malformed value fails with the rule it broke.
errors.Is(suomi_henkilotunnus.Validate("§31052-308T"), suomi_henkilotunnus.Characters) // true
```

## Tutorial

### 1. Validate what the user typed

```go
package main

import (
	"fmt"

	suomi_henkilotunnus "github.com/publicprojects-io/suomi-henkilotunnus/implementations/go"
)

func main() {
	typed := "131052-308T"
	if err := suomi_henkilotunnus.Validate(typed); err == nil {
		// Accept the value.
		fmt.Println("accepted")
	}
	// Output:
	// accepted
}
```

### 2. Tell the user what is wrong

```go
package main

import (
	"errors"
	"fmt"

	suomi_henkilotunnus "github.com/publicprojects-io/suomi-henkilotunnus/implementations/go"
)

func main() {
	message := func(err error) string {
		switch {
		case errors.Is(err, suomi_henkilotunnus.Characters):
			return "This number contains characters that are not allowed."
		case errors.Is(err, suomi_henkilotunnus.Length):
			return "This number has the wrong number of characters."
		case errors.Is(err, suomi_henkilotunnus.Checksum):
			return "This number looks mistyped: its check digit does not match."
		case errors.Is(err, suomi_henkilotunnus.Date):
			return "The date of birth in this number is not a real date."
		case errors.Is(err, suomi_henkilotunnus.Structure):
			return "This number does not follow the issuing rules."
		}
		return "This number is not valid."
	}

	fmt.Println(message(suomi_henkilotunnus.Validate("§31052-308T")))
	// Output:
	// This number contains characters that are not allowed.
}
```

### 3. Keep the validated value

```go
package main

import (
	"fmt"

	suomi_henkilotunnus "github.com/publicprojects-io/suomi-henkilotunnus/implementations/go"
)

func main() {
	id, err := suomi_henkilotunnus.Parse("131052-308T")
	if err != nil {
		panic(err)
	}
	fmt.Println(id)
	fmt.Printf("stored %d characters\n", len(id.String()))
	// Output:
	// 131052-308T
	// stored 11 characters
}
```

### 4. Normalize before storing

```go
package main

import (
	"fmt"

	suomi_henkilotunnus "github.com/publicprojects-io/suomi-henkilotunnus/implementations/go"
)

func main() {
	fmt.Println(suomi_henkilotunnus.Compact("131052-308T"))
	// Output:
	// 131052-308T
}
```

### 5. Check many values at once

```go
package main

import (
	"fmt"

	suomi_henkilotunnus "github.com/publicprojects-io/suomi-henkilotunnus/implementations/go"
)

func main() {
	inputs := []string{"131052-308T", "§31052-308T", ""}
	var accepted []string
	problems := 0
	for _, value := range inputs {
		if suomi_henkilotunnus.IsValid(value) {
			accepted = append(accepted, value)
		} else {
			problems++
		}
	}
	fmt.Println(len(accepted), problems)
	// Output:
	// 1 2
}
```

### 6. Catch an invalid value

```go
package main

import (
	"errors"
	"fmt"

	suomi_henkilotunnus "github.com/publicprojects-io/suomi-henkilotunnus/implementations/go"
)

func main() {
	_, err := suomi_henkilotunnus.Parse("§31052-308T")
	var kind suomi_henkilotunnus.ErrorKind
	fmt.Println(errors.As(err, &kind), kind == suomi_henkilotunnus.Characters)
	fmt.Println(err)
	// Output:
	// true true
	// characters that cannot appear in this identifier
}
```

## Examples

Every row below is a test in this package.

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

## Format

11 characters in the format DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+, -, or A), ZZZ is an individual number (odd male, even female), Q is the checksum.

## Validation rules

DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is re-cased.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `Characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `131052x308T` |
| `Length` | too few or too many characters once separators are removed | `131052-308` |
| `Date` | the embedded date of birth is not a real calendar date | `311152-308T` |
| `Structure` | a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued | `131052-001T` |
| `Checksum` | the check digit or check letter does not match the rest of the number, which usually means a typing mistake | `131052-308U` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `Validate(value string) error` | Check a value; on failure, return the `ErrorKind` of the rule it broke. |
| `IsValid(value string) bool` | Check a value when only yes or no matters. |
| `Compact(value string) string` | The normalized form that is validated and stored. |
| `SuomiHenkilotunnus` | A validated value: `Parse` (returns an error), `String`, `MarshalText`, `UnmarshalText`; comparable with `==`. |
| `ErrorKind` | `Characters`, `Length`, `Checksum`, `Date`, `Structure`; implements `error`, so `errors.Is` and `errors.As` work. |

Every exported function is total over strings: none panics. Full documentation is in the Go doc comments (`go doc`).

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the Go doc comments and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** `go vet` clean; byte-level ASCII tests, as the Rust crate's.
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
go test ./...   # unit tests, worked examples and the README examples
go vet ./...
```

## References

- [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))
- [Specification](spec/index.md)
- Lily Design System `suomi-henkilotunnus-input` and `suomi-henkilotunnus-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
