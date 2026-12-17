# suomi-henkilotunnus-with-java

Validate the **Personal Identity Code (HETU)** of **Finland** — Henkilötunnus (HETU) (Suomi) — in Java.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Java twin of the Rust crate [`suomi-henkilotunnus`](https://github.com/publicprojects-io/suomi-henkilotunnus/tree/main/implementations/rust): same rules, same results.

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

Maven:

```xml
<dependency>
  <groupId>io.publicprojects</groupId>
  <artifactId>suomi-henkilotunnus-with-java</artifactId>
  <version>0.1.1</version>
</dependency>
```

Gradle:

```kotlin
implementation("io.publicprojects:suomi-henkilotunnus-with-java:0.1.1")
```

The package needs Java 17 or later. Its Java package is `io.publicprojects.suomi_henkilotunnus` (the JPMS module has the same name), so it can be used alongside the other identifier packages of this family.

## Quick start

```java
import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus;

// A well-formed value passes.
SuomiHenkilotunnus.validate("131052-308T"); // Optional.empty
SuomiHenkilotunnus.isValid("131052-308T"); // true

// A malformed value fails with the rule it broke.
SuomiHenkilotunnus.validate("\u00a731052-308T"); // Optional[CHARACTERS]
```

## Tutorial

### 1. Validate what the user typed

```java
import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus;
import io.publicprojects.suomi_henkilotunnus.ErrorKind;
import io.publicprojects.suomi_henkilotunnus.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

String typed = "131052-308T";
if (SuomiHenkilotunnus.validate(typed).isEmpty()) {
    // Accept the value.
}
assertTrue(SuomiHenkilotunnus.isValid(typed));
```

### 2. Tell the user what is wrong

```java
import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus;
import io.publicprojects.suomi_henkilotunnus.ErrorKind;
import io.publicprojects.suomi_henkilotunnus.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

java.util.function.Function<ErrorKind, String> message = error -> switch (error) {
        case CHARACTERS -> "This number contains characters that are not allowed.";
        case LENGTH -> "This number has the wrong number of characters.";
        case CHECKSUM -> "This number looks mistyped: its check digit does not match.";
        case DATE -> "The date of birth in this number is not a real date.";
        case STRUCTURE -> "This number does not follow the issuing rules.";
};

Optional<ErrorKind> error = SuomiHenkilotunnus.validate("\u00a731052-308T");
assertEquals("This number contains characters that are not allowed.", error.map(message).orElse(""));
```

### 3. Keep the validated value

```java
import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus;
import io.publicprojects.suomi_henkilotunnus.ErrorKind;
import io.publicprojects.suomi_henkilotunnus.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

SuomiHenkilotunnus id = SuomiHenkilotunnus.parse("131052-308T");
assertEquals("131052-308T", id.value());
assertEquals("stored 11 characters", "stored " + id.value().length() + " characters");
```

### 4. Normalize before storing

```java
import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus;
import io.publicprojects.suomi_henkilotunnus.ErrorKind;
import io.publicprojects.suomi_henkilotunnus.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

assertEquals("131052-308T", SuomiHenkilotunnus.compact("131052-308T"));
```

### 5. Check many values at once

```java
import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus;
import io.publicprojects.suomi_henkilotunnus.ErrorKind;
import io.publicprojects.suomi_henkilotunnus.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

List<String> inputs = List.of("131052-308T", "\u00a731052-308T", "");
List<String> accepted = inputs.stream().filter(SuomiHenkilotunnus::isValid).toList();
assertEquals(List.of("131052-308T"), accepted);

long problems = inputs.stream().map(SuomiHenkilotunnus::validate).filter(Optional::isPresent).count();
assertEquals(2, problems);
```

### 6. Catch an invalid value

```java
import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus;
import io.publicprojects.suomi_henkilotunnus.ErrorKind;
import io.publicprojects.suomi_henkilotunnus.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

IdentifierException thrown = assertThrows(IdentifierException.class, () -> SuomiHenkilotunnus.parse("\u00a731052-308T"));
assertEquals(ErrorKind.CHARACTERS, thrown.kind());
assertTrue(SuomiHenkilotunnus.tryParse("\u00a731052-308T").isEmpty());
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `131052-308T` | `Optional.empty()` |
| `131052-308U` | `Optional.of(ErrorKind.CHECKSUM)` |
| `311152-308T` | `Optional.of(ErrorKind.DATE)` |
| `131052-001T` | `Optional.of(ErrorKind.STRUCTURE)` |
| `131052-308` | `Optional.of(ErrorKind.LENGTH)` |
| `131052x308T` | `Optional.of(ErrorKind.CHARACTERS)` |
| `131052-308t` | `Optional.of(ErrorKind.CHARACTERS)` |
| `311280-888Y` | `Optional.empty()` |
| `131052+308T` | `Optional.empty()` |
| `131052U308T` | `Optional.empty()` |
| `290200A002C` | `Optional.empty()` |
| `290200+002C` | `Optional.of(ErrorKind.DATE)` |
| `131052-001B` | `Optional.of(ErrorKind.STRUCTURE)` |
| `131052-900T` | `Optional.of(ErrorKind.STRUCTURE)` |
| `131052-308A` | `Optional.of(ErrorKind.CHECKSUM)` |
| `§31052-308T` | `Optional.of(ErrorKind.CHARACTERS)` |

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
| `SuomiHenkilotunnus.validate(String) : Optional<ErrorKind>` | Check a value; on failure, name the rule it broke. |
| `SuomiHenkilotunnus.isValid(String) : boolean` | Check a value when only yes or no matters. |
| `SuomiHenkilotunnus.compact(String) : String` | The normalized form that is validated and stored. |
| `SuomiHenkilotunnus` | A validated value: `parse` (throws), `tryParse` (returns `Optional`), `value`, `toString`, `equals`, `hashCode`, `compareTo`. |
| `ErrorKind` | `CHARACTERS`, `LENGTH`, `CHECKSUM`, `DATE`, `STRUCTURE`; `description()` gives a fixed description. |
| `IdentifierException` | Thrown by `parse`; `kind()` names the rule. Extends `IllegalArgumentException`. |

A null string is a programming error, not invalid data: every method throws `NullPointerException` for it. Full documentation is in the Javadoc.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the Javadoc and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Compiled with `-Xlint:all -Werror`; the class is final and immutable.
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
mvn verify        # compile with all lint warnings as errors, then run the tests
mvn javadoc:javadoc
```

## References

- [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))
- [Specification](spec/index.md)
- Lily Design System `suomi-henkilotunnus-input` and `suomi-henkilotunnus-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
