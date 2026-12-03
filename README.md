# Personal Identity Code (HETU) (Finland)

Validate the **Personal Identity Code (HETU)** of **Finland** — Henkilötunnus (HETU) (Suomi) across
15 programming languages, backed by a single language-neutral specification.

## At a glance

| | |
|---|---|
| Country | Finland (Suomi), ISO 3166 code `FI` |
| Identifier | Personal Identity Code (HETU) |
| Native name | Henkilötunnus (HETU) |
| Example | `131052-308T` (compact form `131052-308T`) |
| Check digit | yes, verified by every package |
| Error kinds reported | `Characters`, `Length`, `Date`, `Structure`, `Checksum` |

Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+ for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males and even for females; for people born in Finland the range is 002–899), and Q is the check character (a digit or letter from a defined alphabet). Example: 311280-888Y.

**Where to find it:** Finnish ID card, passport, residence permit, driving licence, and the Suomi.fi portal.

## Format and validation rules

**Format:** 11 characters in the format DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+, -, or A), ZZZ is an individual number (odd male, even female), Q is the checksum.

**Rules:** DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is re-cased.

Validation is not verification: a valid value is well formed, not proof that the identifier was
issued or belongs to a particular person.

## Specification

- [Language-neutral specification](../specifications/suomi-henkilotunnus-with-specifications/spec/index.md)
- [Algorithm (pseudocode)](../specifications/suomi-henkilotunnus-with-specifications/spec/algorithm.md)
- [Test vectors (JSON)](../specifications/suomi-henkilotunnus-with-specifications/test-vectors.json)
- [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))

## Implementations

Every package is standalone, has zero runtime dependencies, and agrees with the Rust reference
crate on every input:

| Language | Package | Documentation | Package spec |
|---|---|---|---|
| C | [`suomi-henkilotunnus-c`](suomi-henkilotunnus-c/) | [README](suomi-henkilotunnus-c/README.md) | [spec](suomi-henkilotunnus-c/spec/index.md) |
| C++ | [`suomi-henkilotunnus-cpp`](suomi-henkilotunnus-cpp/) | [README](suomi-henkilotunnus-cpp/README.md) | [spec](suomi-henkilotunnus-cpp/spec/index.md) |
| C# | [`suomi-henkilotunnus-csharp`](suomi-henkilotunnus-csharp/) | [README](suomi-henkilotunnus-csharp/README.md) | [spec](suomi-henkilotunnus-csharp/spec/index.md) |
| Elixir | [`suomi-henkilotunnus-elixir`](suomi-henkilotunnus-elixir/) | [README](suomi-henkilotunnus-elixir/README.md) | [spec](suomi-henkilotunnus-elixir/spec/index.md) |
| Go | [`suomi-henkilotunnus-go`](suomi-henkilotunnus-go/) | [README](suomi-henkilotunnus-go/README.md) | [spec](suomi-henkilotunnus-go/spec/index.md) |
| Java | [`suomi-henkilotunnus-java`](suomi-henkilotunnus-java/) | [README](suomi-henkilotunnus-java/README.md) | [spec](suomi-henkilotunnus-java/spec/index.md) |
| JavaScript | [`suomi-henkilotunnus-javascript`](suomi-henkilotunnus-javascript/) | [README](suomi-henkilotunnus-javascript/README.md) | [spec](suomi-henkilotunnus-javascript/spec/index.md) |
| Kotlin | [`suomi-henkilotunnus-kotlin`](suomi-henkilotunnus-kotlin/) | [README](suomi-henkilotunnus-kotlin/README.md) | [spec](suomi-henkilotunnus-kotlin/spec/index.md) |
| PHP | [`suomi-henkilotunnus-php`](suomi-henkilotunnus-php/) | [README](suomi-henkilotunnus-php/README.md) | [spec](suomi-henkilotunnus-php/spec/index.md) |
| Python | [`suomi-henkilotunnus-python`](suomi-henkilotunnus-python/) | [README](suomi-henkilotunnus-python/README.md) | [spec](suomi-henkilotunnus-python/spec/index.md) |
| Ruby | [`suomi-henkilotunnus-ruby`](suomi-henkilotunnus-ruby/) | [README](suomi-henkilotunnus-ruby/README.md) | [spec](suomi-henkilotunnus-ruby/spec/index.md) |
| Rust | [`suomi-henkilotunnus-rust`](suomi-henkilotunnus-rust/) | [README](suomi-henkilotunnus-rust/README.md) | [spec](suomi-henkilotunnus-rust/spec/index.md) |
| Swift | [`suomi-henkilotunnus-swift`](suomi-henkilotunnus-swift/) | [README](suomi-henkilotunnus-swift/README.md) | [spec](suomi-henkilotunnus-swift/spec/index.md) |
| TypeScript | [`suomi-henkilotunnus-typescript`](suomi-henkilotunnus-typescript/) | [README](suomi-henkilotunnus-typescript/README.md) | [spec](suomi-henkilotunnus-typescript/spec/index.md) |
| Zig | [`suomi-henkilotunnus-zig`](suomi-henkilotunnus-zig/) | [README](suomi-henkilotunnus-zig/README.md) | [spec](suomi-henkilotunnus-zig/spec/index.md) |

## Privacy and security

A national identifier is personal data. Validate it at the point of entry, store it only where
needed, and keep it out of logs, URLs, analytics, and error messages. None of these packages log,
store, or transmit input, and their errors carry no part of the rejected value.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](../LICENSE.md).
