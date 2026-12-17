# suomi-henkilotunnus-with-c

Validate the **Personal Identity Code (HETU)** of **Finland** — Henkilötunnus (HETU) (Suomi) — in C.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The C twin of the Rust crate [`suomi-henkilotunnus`](https://github.com/publicprojects-io/suomi-henkilotunnus/tree/main/implementations/rust): same rules, same results.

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

Copy `include/suomi_henkilotunnus.h` and `src/suomi_henkilotunnus.c` into your project, or build the static library:

```sh
make            # build/libsuomi_henkilotunnus.a
make test       # unit tests, worked examples, README examples, and a sanitizer run
```

or with CMake:

```sh
cmake -S . -B build/cmake && cmake --build build/cmake && ctest --test-dir build/cmake
```

The library needs a C11 compiler and nothing else: no allocation in the common case, no global state, no locale. Include it as `#include "suomi_henkilotunnus.h"`.

## Quick start

```c
#include "suomi_henkilotunnus.h"

/* A well-formed value passes. */
suomi_henkilotunnus_validate("131052-308T"); /* SUOMI_HENKILOTUNNUS_OK */
suomi_henkilotunnus_is_valid("131052-308T"); /* true */

/* A malformed value fails with the rule it broke. */
suomi_henkilotunnus_validate("§31052-308T"); /* SUOMI_HENKILOTUNNUS_CHARACTERS */
```

## Tutorial

### 1. Validate what the user typed

```c
#include <assert.h>
#include "suomi_henkilotunnus.h"

void example_validate(void) {
    const char *typed = "131052-308T";
    if (suomi_henkilotunnus_validate(typed) == SUOMI_HENKILOTUNNUS_OK) {
        /* Accept the value. */
    }
    assert(suomi_henkilotunnus_is_valid(typed));
}
```

### 2. Tell the user what is wrong

```c
#include <assert.h>
#include <string.h>
#include "suomi_henkilotunnus.h"

static const char *message(suomi_henkilotunnus_result result) {
    switch (result) {
    case SUOMI_HENKILOTUNNUS_OK:
        return "";
    case SUOMI_HENKILOTUNNUS_CHARACTERS:
        return "This number contains characters that are not allowed.";
    case SUOMI_HENKILOTUNNUS_LENGTH:
        return "This number has the wrong number of characters.";
    case SUOMI_HENKILOTUNNUS_CHECKSUM:
        return "This number looks mistyped: its check digit does not match.";
    case SUOMI_HENKILOTUNNUS_DATE:
        return "The date of birth in this number is not a real date.";
    case SUOMI_HENKILOTUNNUS_STRUCTURE:
        return "This number does not follow the issuing rules.";
    }
    return "This number is not valid.";
}

void example_message(void) {
    assert(strcmp(message(suomi_henkilotunnus_validate("§31052-308T")), "This number contains characters that are not allowed.") == 0);
}
```

### 3. Keep the validated value

```c
#include <assert.h>
#include <string.h>
#include "suomi_henkilotunnus.h"

void example_parse(void) {
    suomi_henkilotunnus_value id;
    if (suomi_henkilotunnus_parse("131052-308T", &id) == SUOMI_HENKILOTUNNUS_OK) {
        /* id.compact holds the compact form, ready to store. */
        assert(strcmp(id.compact, "131052-308T") == 0);
    }
}
```

### 4. Normalize before storing

```c
#include <assert.h>
#include <string.h>
#include "suomi_henkilotunnus.h"

void example_compact(void) {
    char out[64];
    /* Returns the length the compact form needs, like snprintf. */
    size_t needed = suomi_henkilotunnus_compact("131052-308T", out, sizeof out);
    assert(needed < sizeof out);
    assert(strcmp(out, "131052-308T") == 0);
}
```

### 5. Check many values at once

```c
#include <assert.h>
#include "suomi_henkilotunnus.h"

void example_many(void) {
    const char *inputs[] = {"131052-308T", "§31052-308T", ""};
    size_t accepted = 0;
    size_t problems = 0;
    for (size_t i = 0; i < sizeof inputs / sizeof inputs[0]; i++) {
        if (suomi_henkilotunnus_is_valid(inputs[i])) {
            accepted++;
        } else {
            problems++;
        }
    }
    assert(accepted == 1 && problems == 2);
}
```

### 6. Describe an invalid value

```c
#include <assert.h>
#include <string.h>
#include "suomi_henkilotunnus.h"

void example_describe(void) {
    suomi_henkilotunnus_result result = suomi_henkilotunnus_validate("§31052-308T");
    assert(result == SUOMI_HENKILOTUNNUS_CHARACTERS);
    /* The description names the rule; it never contains any part of the input. */
    assert(strcmp(suomi_henkilotunnus_describe(result), "characters that cannot appear in this identifier") == 0);
}
```

## Examples

Every row below is a test in this package.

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

## Format

11 characters in the format DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+, -, or A), ZZZ is an individual number (odd male, even female), Q is the checksum.

## Validation rules

DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is re-cased.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `SUOMI_HENKILOTUNNUS_CHARACTERS` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `131052x308T` |
| `SUOMI_HENKILOTUNNUS_LENGTH` | too few or too many characters once separators are removed | `131052-308` |
| `SUOMI_HENKILOTUNNUS_DATE` | the embedded date of birth is not a real calendar date | `311152-308T` |
| `SUOMI_HENKILOTUNNUS_STRUCTURE` | a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued | `131052-001T` |
| `SUOMI_HENKILOTUNNUS_CHECKSUM` | the check digit or check letter does not match the rest of the number, which usually means a typing mistake | `131052-308U` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `suomi_henkilotunnus_result suomi_henkilotunnus_validate(const char *value)` | Check a value: `SUOMI_HENKILOTUNNUS_OK`, or the kind of the first rule it broke. |
| `bool suomi_henkilotunnus_is_valid(const char *value)` | Check a value when only yes or no matters. |
| `size_t suomi_henkilotunnus_compact(const char *value, char *out, size_t out_size)` | Write the normalized form that is validated and stored; returns the length it needs, like `snprintf`. |
| `suomi_henkilotunnus_validate_n`, `suomi_henkilotunnus_is_valid_n`, `suomi_henkilotunnus_compact_n` | The same, for a string given by pointer and length (which may hold NUL bytes). |
| `suomi_henkilotunnus_result suomi_henkilotunnus_parse(const char *value, suomi_henkilotunnus_value *out)` | Validate and keep the compact form in a `suomi_henkilotunnus_value`. |
| `const char *suomi_henkilotunnus_describe(suomi_henkilotunnus_result result)` | A short description of the rule, which never contains any part of the input. |
| `suomi_henkilotunnus_result` | `SUOMI_HENKILOTUNNUS_OK` (0), `SUOMI_HENKILOTUNNUS_CHARACTERS`, `SUOMI_HENKILOTUNNUS_LENGTH`, `SUOMI_HENKILOTUNNUS_CHECKSUM`, `SUOMI_HENKILOTUNNUS_DATE`, `SUOMI_HENKILOTUNNUS_STRUCTURE`. |

Every function is total over NUL-terminated strings, of any length and any bytes, and never reads or writes out of bounds. A `NULL` value is rejected as `SUOMI_HENKILOTUNNUS_CHARACTERS` (and compacts to the empty string). Every public symbol starts with `suomi_henkilotunnus_` or `SUOMI_HENKILOTUNNUS_`, so this library links together with the other libraries of its family. Full documentation is in the Doxygen comments of `include/suomi_henkilotunnus.h`.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the Doxygen comments and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Built with `-std=c11 -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion`, and tested under AddressSanitizer and UndefinedBehaviorSanitizer; byte-level ASCII tests, as the Rust crate's.
- **No allocation in the common case.** The compact form is built in a 256-byte stack buffer; only a compact form longer than that (far beyond any identifier) is built on the heap, so even a very long string gets exactly the Rust crate's answer.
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
make test    # unit tests, worked examples, README examples, sanitizer run
make clean
```

## References

- [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))
- [Specification](spec/index.md)
- Lily Design System `suomi-henkilotunnus-input` and `suomi-henkilotunnus-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
