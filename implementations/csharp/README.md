# PublicProjects.SuomiHenkilotunnus

Validate the **Personal Identity Code (HETU)** of **Finland** — Henkilötunnus (HETU) (Suomi) — in C#.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The C# twin of the Rust crate [`suomi-henkilotunnus`](https://github.com/publicprojects-io/suomi-henkilotunnus/tree/main/implementations/rust): same rules, same results.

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
dotnet add package PublicProjects.SuomiHenkilotunnus
```

The package targets .NET 8 or later. Everything is in the `PublicProjects` namespace, under names unique to this identifier, so it can be used alongside the other identifier packages of this family.

## Quick start

```csharp
using PublicProjects;

// A well-formed value passes.
SuomiHenkilotunnus.Validate("131052-308T"); // null
SuomiHenkilotunnus.IsValid("131052-308T"); // true

// A malformed value fails with the rule it broke.
SuomiHenkilotunnus.Validate("\u00a731052-308T"); // SuomiHenkilotunnusError.Characters
```

## Tutorial

### 1. Validate what the user typed

```csharp
using PublicProjects;
using Xunit;

var typed = "131052-308T";
if (SuomiHenkilotunnus.Validate(typed) is null)
{
    // Accept the value.
}
Assert.True(SuomiHenkilotunnus.IsValid(typed));
```

### 2. Tell the user what is wrong

```csharp
using PublicProjects;
using Xunit;

static string Message(SuomiHenkilotunnusError error) => error switch
{
        SuomiHenkilotunnusError.Characters => "This number contains characters that are not allowed.",
        SuomiHenkilotunnusError.Length => "This number has the wrong number of characters.",
        SuomiHenkilotunnusError.Checksum => "This number looks mistyped: its check digit does not match.",
        SuomiHenkilotunnusError.Date => "The date of birth in this number is not a real date.",
        SuomiHenkilotunnusError.Structure => "This number does not follow the issuing rules.",
    _ => "This number is not valid.",
};

var error = SuomiHenkilotunnus.Validate("\u00a731052-308T");
Assert.Equal("This number contains characters that are not allowed.", error is { } e ? Message(e) : "");
```

### 3. Keep the validated value

```csharp
using PublicProjects;
using Xunit;

static string Record(SuomiHenkilotunnus id) => $"stored {id.Value.Length} characters";

var id = SuomiHenkilotunnus.Parse("131052-308T");
Assert.Equal("131052-308T", id.Value);
Assert.Equal("stored 11 characters", Record(id));
```

### 4. Normalize before storing

```csharp
using PublicProjects;
using Xunit;

Assert.Equal("131052-308T", SuomiHenkilotunnus.Compact("131052-308T"));
```

### 5. Check many values at once

```csharp
using PublicProjects;
using Xunit;

string[] inputs = ["131052-308T", "\u00a731052-308T", ""];
var accepted = inputs.Where(SuomiHenkilotunnus.IsValid).ToArray();
Assert.Equal(new[] { "131052-308T" }, accepted);

var problems = inputs.Select(SuomiHenkilotunnus.Validate).Where(error => error is not null).ToArray();
Assert.Equal(2, problems.Length);
```

### 6. Catch an invalid value

```csharp
using PublicProjects;
using Xunit;

var thrown = Assert.Throws<SuomiHenkilotunnusException>(() => SuomiHenkilotunnus.Parse("\u00a731052-308T"));
Assert.Equal(SuomiHenkilotunnusError.Characters, thrown.Error);
Assert.False(SuomiHenkilotunnus.TryParse("\u00a731052-308T", out _));
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `131052-308T` | `null` |
| `131052-308U` | `SuomiHenkilotunnusError.Checksum` |
| `311152-308T` | `SuomiHenkilotunnusError.Date` |
| `131052-001T` | `SuomiHenkilotunnusError.Structure` |
| `131052-308` | `SuomiHenkilotunnusError.Length` |
| `131052x308T` | `SuomiHenkilotunnusError.Characters` |
| `131052-308t` | `SuomiHenkilotunnusError.Characters` |
| `311280-888Y` | `null` |
| `131052+308T` | `null` |
| `131052U308T` | `null` |
| `290200A002C` | `null` |
| `290200+002C` | `SuomiHenkilotunnusError.Date` |
| `131052-001B` | `SuomiHenkilotunnusError.Structure` |
| `131052-900T` | `SuomiHenkilotunnusError.Structure` |
| `131052-308A` | `SuomiHenkilotunnusError.Checksum` |
| `§31052-308T` | `SuomiHenkilotunnusError.Characters` |

## Format

11 characters in the format DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+, -, or A), ZZZ is an individual number (odd male, even female), Q is the checksum.

## Validation rules

DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is re-cased.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `SuomiHenkilotunnusError.Characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `131052x308T` |
| `SuomiHenkilotunnusError.Length` | too few or too many characters once separators are removed | `131052-308` |
| `SuomiHenkilotunnusError.Date` | the embedded date of birth is not a real calendar date | `311152-308T` |
| `SuomiHenkilotunnusError.Structure` | a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued | `131052-001T` |
| `SuomiHenkilotunnusError.Checksum` | the check digit or check letter does not match the rest of the number, which usually means a typing mistake | `131052-308U` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `SuomiHenkilotunnus.Validate(string) : SuomiHenkilotunnusError?` | Check a value; on failure, name the rule it broke. |
| `SuomiHenkilotunnus.IsValid(string?) : bool` | Check a value when only yes or no matters. |
| `SuomiHenkilotunnus.Compact(string) : string` | The normalized form that is validated and stored. |
| `SuomiHenkilotunnus` | A validated value: `Parse` (throws), `TryParse`, `Value`, `ToString`, equality; implements `IParsable`. |
| `SuomiHenkilotunnusError` | `Characters`, `Length`, `Checksum`, `Date`, `Structure`. |
| `SuomiHenkilotunnus.Describe(SuomiHenkilotunnusError) : string` | A fixed description of each error kind. |
| `SuomiHenkilotunnusException` | Thrown by `Parse`; `Error` names the rule. Extends `FormatException`. |

A null string is a programming error, not invalid data: `Validate`, `Compact` and `Parse` throw `ArgumentNullException`, while `IsValid` and `TryParse` return false. Full documentation is in the XML documentation comments.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the XML documentation and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Nullable reference types, warnings as errors, and the recommended .NET analyzers; trimming- and AOT-compatible.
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
dotnet test     # unit tests, worked examples and the README examples
dotnet pack -c Release
```

## References

- [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))
- [Specification](spec/index.md)
- Lily Design System `suomi-henkilotunnus-input` and `suomi-henkilotunnus-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
