//! # Personal Identity Code (HETU) — Finland
//!
//! Validate the Personal Identity Code (HETU) of Finland (Henkilötunnus (HETU)).
//!
//! Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+
//! for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males
//! and even for females; for people born in Finland the range is 002–899), and Q is the check
//! character (a digit or letter from a defined alphabet). Example: 311280-888Y.
//!
//! **Where to find it:** Finnish ID card, passport, residence permit, driving licence, and the
//! Suomi.fi portal.
//!
//! |  |  |
//! |---|---|
//! | Country | Finland (Suomi), ISO 3166 code `FI` |
//! | Identifier | Personal Identity Code (HETU) |
//! | Native name | Henkilötunnus (HETU) |
//! | Check digit | yes, verified by this crate |
//! | Errors this crate can report | [`Error::Characters`], [`Error::Length`], [`Error::Date`], [`Error::Structure`], [`Error::Checksum`] |
//!
//! ## Format
//!
//! 11 characters in the format DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+,
//! -, or A), ZZZ is an individual number (odd male, even female), Q is the checksum.
//!
//! ## Validation rules
//!
//! DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
//! three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
//! number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing
//! is re-cased.
//!
//! The rules are tried in order and the first one broken is reported:
//!
//! - [`Error::Characters`]: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
//! - [`Error::Length`]: too few or too many characters once separators are removed.
//! - [`Error::Date`]: the embedded date of birth is not a real calendar date.
//! - [`Error::Structure`]: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
//! - [`Error::Checksum`]: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
//!
//! A string that breaks a rule is invalid data, so it is reported, never repaired: nothing is
//! trimmed to length, padded, re-cased or guessed. A value that passes is well formed; it does not
//! prove that the identifier was issued, or that it belongs to the person presenting it.
//!
//! ## Normalization
//!
//! The identifier as the validator reads it: separators removed (removes spaces only, because "-"
//! is a century sign); nothing else is touched. See [`compact`].
//!
//! ## Quick start
//!
//! ```
//! use suomi_henkilotunnus::{is_valid, validate, Error};
//!
//! assert_eq!(validate("131052-308T"), Ok(()));
//! assert!(is_valid("131052-308T"));
//! assert_eq!(validate("§31052-308T"), Err(Error::Characters));
//! ```
//!
//! ## Handling errors
//!
//! Every [`Error`] variant names the rule that failed, so a form can say exactly what is wrong.
//!
//! ```
//! use suomi_henkilotunnus::{validate, Error};
//!
//! match validate("131052-308T") {
//!     Ok(()) => println!("valid"),
//!     Err(Error::Characters) => println!("characters: {error_text}", error_text = Error::Characters),
//!     Err(Error::Length) => println!("length: {error_text}", error_text = Error::Length),
//!     Err(Error::Date) => println!("date: {error_text}", error_text = Error::Date),
//!     Err(Error::Structure) => println!("structure: {error_text}", error_text = Error::Structure),
//!     Err(Error::Checksum) => println!("checksum: {error_text}", error_text = Error::Checksum),
//!     Err(other) => println!("invalid: {other}"),
//! }
//! ```
//!
//! ## Keeping a validated value
//!
//! [`SuomiHenkilotunnus`] holds an identifier that has passed [`validate`], in its [`compact`]
//! form, so code that
//! receives one never needs to validate it again.
//!
//! ```
//! use suomi_henkilotunnus::SuomiHenkilotunnus;
//!
//! let id: SuomiHenkilotunnus = "131052-308T".parse()?;
//! assert_eq!(id.as_str(), "131052-308T");
//! # Ok::<(), suomi_henkilotunnus::Error>(())
//! ```
//!
//! ## Worked examples
//!
//! ```
//! use suomi_henkilotunnus::{validate, Error};
//!
//! assert_eq!(validate("131052-308T"), Ok(()));
//! assert_eq!(validate("131052-308U"), Err(Error::Checksum));
//! assert_eq!(validate("311152-308T"), Err(Error::Date));
//! assert_eq!(validate("131052-001T"), Err(Error::Structure));
//! assert_eq!(validate("131052-308"), Err(Error::Length));
//! assert_eq!(validate("131052x308T"), Err(Error::Characters));
//! assert_eq!(validate("131052-308t"), Err(Error::Characters));
//! assert_eq!(validate("311280-888Y"), Ok(()));
//! assert_eq!(validate("131052+308T"), Ok(()));
//! assert_eq!(validate("131052U308T"), Ok(()));
//! assert_eq!(validate("290200A002C"), Ok(()));
//! assert_eq!(validate("290200+002C"), Err(Error::Date));
//! assert_eq!(validate("131052-001B"), Err(Error::Structure));
//! assert_eq!(validate("131052-900T"), Err(Error::Structure));
//! assert_eq!(validate("131052-308A"), Err(Error::Checksum));
//! assert_eq!(validate("§31052-308T"), Err(Error::Characters));
//! ```
//!
//! ## Privacy
//!
//! A national identifier is personal data. Validate it where it is entered, store it only where
//! it is needed, and keep it out of logs, URLs and error messages. This crate never logs, stores or
//! transmits anything; [`Error`] values carry no part of the input.
//!
//! ## Specification
//!
//! The contract this crate implements, with every rule and worked example, is in `spec/index.md`
//! in the crate's source. The spec is the source of truth: a change to a rule changes the spec,
//! the code, this documentation and the tests together.
//!
//! ## References
//!
//! - [Personal identity code (Finland)](https://en.wikipedia.org/wiki/Personal_identity_code_(Finland))
//! - Lily Design System `suomi-henkilotunnus-input` and `suomi-henkilotunnus-view` components, whose documented format
//!   and validator this crate follows.
//!
#![forbid(unsafe_code)]
#![deny(missing_docs)]
#![deny(clippy::pedantic)]

use core::fmt;
use core::str::FromStr;

/// Why an identifier failed validation: which rule it broke.
///
/// [`validate`] reports the first rule broken. The variants are the same in every identifier
/// crate of this family, so code that handles several identifiers can treat their errors alike.
/// An `Error` carries no part of the rejected input, so it is safe to log.
///
/// # Examples
///
/// ```
/// use suomi_henkilotunnus::{validate, Error};
///
/// let error = validate("§31052-308T").unwrap_err();
/// assert_eq!(error, Error::Characters);
/// assert_eq!(error.to_string(), "characters that cannot appear in this identifier");
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    /// Characters that cannot appear in this identifier. This crate reports it for a character
    /// outside the identifier's alphabet, such as a letter where only digits belong, a lower-case
    /// letter, or a symbol.
    ///
    /// ```
    /// assert_eq!(suomi_henkilotunnus::validate("131052x308T"), Err(suomi_henkilotunnus::Error::Characters));
    /// ```
    Characters,

    /// The wrong number of characters. This crate reports it for too few or too many characters
    /// once separators are removed.
    ///
    /// ```
    /// assert_eq!(suomi_henkilotunnus::validate("131052-308"), Err(suomi_henkilotunnus::Error::Length));
    /// ```
    Length,

    /// The check digit or check letter does not match. This crate reports it for the check digit or
    /// check letter does not match the rest of the number, which usually means a typing mistake.
    ///
    /// ```
    /// assert_eq!(suomi_henkilotunnus::validate("131052-308U"), Err(suomi_henkilotunnus::Error::Checksum));
    /// ```
    Checksum,

    /// An embedded date of birth that is not a real calendar date. This crate reports it for the
    /// embedded date of birth is not a real calendar date.
    ///
    /// ```
    /// assert_eq!(suomi_henkilotunnus::validate("311152-308T"), Err(suomi_henkilotunnus::Error::Date));
    /// ```
    Date,

    /// Another structural rule of the scheme (an unassigned prefix, a reserved block, an impossible
    /// serial). This crate reports it for a rule of the scheme is broken, such as an unassigned
    /// prefix, a reserved block, a region code that does not exist, or a serial that is never
    /// issued.
    ///
    /// ```
    /// assert_eq!(suomi_henkilotunnus::validate("131052-001T"), Err(suomi_henkilotunnus::Error::Structure));
    /// ```
    Structure,
}

/// Writes a short lower-case description of the rule that failed, suitable for a log line or
/// as the basis of a user-facing message.
impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(match self {
            Self::Characters => "characters that cannot appear in this identifier",
            Self::Length => "the wrong number of characters",
            Self::Checksum => "the check digit or check letter does not match",
            Self::Date => "an embedded date that is not a real calendar date",
            Self::Structure => "a structural rule of the scheme is broken",
        })
    }
}

/// `Error` is a standard error, so it works with `?`, `Box<dyn std::error::Error>` and error
/// reporting crates.
impl std::error::Error for Error {}

/// Short alias used by the validator below, so that each rule reads `Err(E::Checksum)`.
type E = Error;

/// Validates a Personal Identity Code (HETU) (Finland).
///
/// DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
/// three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
/// number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing
/// is re-cased.
///
/// The value is first reduced to its [`compact`] form; the rules then run in order and the
/// first one broken is returned.
///
/// # Arguments
///
/// * `value` — the identifier as typed or stored, with or without separators.
///
/// # Returns
///
/// `Ok(())` when every rule passes. A passing value is well formed; it is not proof that the
/// identifier was issued.
///
/// # Errors
///
/// - [`Error::Characters`]: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
/// - [`Error::Length`]: too few or too many characters once separators are removed.
/// - [`Error::Date`]: the embedded date of birth is not a real calendar date.
/// - [`Error::Structure`]: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
/// - [`Error::Checksum`]: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
///
/// # Examples
///
/// ```
/// use suomi_henkilotunnus::{validate, Error};
///
/// assert_eq!(validate("131052-308T"), Ok(()));
/// assert_eq!(validate("§31052-308T"), Err(Error::Characters));
/// ```
pub fn validate(value: &str) -> Result<(), Error> {
    // Separators are removed first, then the identifier's own rules run on what remains.
    validate_compact(&compact(value))
}

/// True when [`validate`] accepts the identifier.
///
/// Use it where only a yes or no is needed, such as filtering a list; use [`validate`] when the
/// reason for a rejection matters.
///
/// # Examples
///
/// ```
/// use suomi_henkilotunnus::is_valid;
///
/// assert!(is_valid("131052-308T"));
/// assert!(!is_valid(""));
/// ```
#[must_use]
pub fn is_valid(value: &str) -> bool {
    validate(value).is_ok()
}

/// A Personal Identity Code (HETU) (Finland) that has passed [`validate`], held in its
/// [`compact`] form.
///
/// The only ways to make one are [`SuomiHenkilotunnus::parse`], [`str::parse`] and [`TryFrom<&str>`], and each
/// validates first, so holding a `SuomiHenkilotunnus` proves the value is well formed. Equality, ordering
/// and hashing use the compact form, so two spellings of the same identifier compare equal.
///
/// # Examples
///
/// ```
/// use suomi_henkilotunnus::SuomiHenkilotunnus;
///
/// let id: SuomiHenkilotunnus = "131052-308T".parse()?;
/// assert_eq!(id.as_str(), "131052-308T");
/// assert_eq!(id.to_string(), "131052-308T");
/// # Ok::<(), suomi_henkilotunnus::Error>(())
/// ```
#[derive(Debug, Clone, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SuomiHenkilotunnus(String);

impl SuomiHenkilotunnus {
    /// Validates the identifier and keeps its [`compact`] form.
    ///
    /// # Errors
    ///
    /// The first rule the identifier breaks, as an [`Error`]; see [`validate`].
    ///
    /// # Examples
    ///
    /// ```
    /// use suomi_henkilotunnus::{SuomiHenkilotunnus, Error};
    ///
    /// assert!(SuomiHenkilotunnus::parse("131052-308T").is_ok());
    /// assert_eq!(SuomiHenkilotunnus::parse("§31052-308T"), Err(Error::Characters));
    /// ```
    pub fn parse(value: &str) -> Result<Self, Error> {
        let normalized = compact(value);
        validate_compact(&normalized)?;
        Ok(Self(normalized))
    }

    /// The identifier in its [`compact`] form.
    ///
    /// # Examples
    ///
    /// ```
    /// let id = suomi_henkilotunnus::SuomiHenkilotunnus::parse("131052-308T").unwrap();
    /// assert_eq!(id.as_str(), "131052-308T");
    /// ```
    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }

    /// The identifier in its [`compact`] form, as an owned string.
    ///
    /// # Examples
    ///
    /// ```
    /// let id = suomi_henkilotunnus::SuomiHenkilotunnus::parse("131052-308T").unwrap();
    /// assert_eq!(id.into_string(), "131052-308T");
    /// ```
    #[must_use]
    pub fn into_string(self) -> String {
        self.0
    }
}

/// Parses with [`SuomiHenkilotunnus::parse`], so `"...".parse::<SuomiHenkilotunnus>()` validates.
impl FromStr for SuomiHenkilotunnus {
    type Err = Error;

    fn from_str(value: &str) -> Result<Self, Error> {
        Self::parse(value)
    }
}

/// Converts with [`SuomiHenkilotunnus::parse`], so `SuomiHenkilotunnus::try_from("...")` validates.
impl TryFrom<&str> for SuomiHenkilotunnus {
    type Error = Error;

    fn try_from(value: &str) -> Result<Self, Error> {
        Self::parse(value)
    }
}

/// Writes the [`compact`] form, without separators.
impl fmt::Display for SuomiHenkilotunnus {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}

/// Borrows the [`compact`] form.
impl AsRef<str> for SuomiHenkilotunnus {
    fn as_ref(&self) -> &str {
        &self.0
    }
}

// ---------------------------------------------------------------------------------------------
// The validator. It receives the compact form and applies the scheme's rules in order,
// returning the first rule broken. Every slice it takes is preceded by a character or
// length check, so slicing never splits a multi-byte character and never panics.

fn validate_compact(s: &str) -> Result<(), E> {
    // Work on bytes so single positions can be matched directly.
    let b = s.as_bytes();
    // Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    // sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    // digits (individual number); position 11 a digit or upper-case check character.
    let shape = s.is_ascii()
        && b.len() == 11
        && is_digits(&s[0..6])
        && matches!(b[6], b'+' | b'-' | b'A'..=b'F' | b'U'..=b'Y')
        && is_digits(&s[7..10])
        && (b[10].is_ascii_digit() || b[10].is_ascii_uppercase());
    // A string of the right length (in characters) has a wrong character somewhere, so it is
    // reported as Characters; any other length is Length.
    if !shape {
        return Err(if s.chars().count() == 11 {
            E::Characters
        } else {
            E::Length
        });
    }
    // The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    let century = match b[6] {
        b'+' => 1800,
        b'A'..=b'F' => 2000,
        _ => 1900,
    };
    // Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if !is_calendar_date(century + field(&s[4..6]), field(&s[2..4]), field(&s[0..2])) {
        return Err(E::Date);
    }
    // Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    // even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    let serial = field(&s[7..10]);
    if !(2..=899).contains(&serial) {
        return Err(E::Structure);
    }
    // The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    // sign left out.
    let n = number(&format!("{}{}", &s[0..6], &s[7..10]));
    // The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    // are left out because they are easily confused with other characters.
    let table = b"0123456789ABCDEFHJKLMNPRSTUVWXY";
    // The remainder modulo 31 picks the character (it is always below 31, so the fallback
    // to 0 is never used).
    let index = usize::try_from(n % 31).unwrap_or(0);
    // Position 11 must be that character; otherwise Checksum.
    if table[index] == b[10] {
        Ok(())
    } else {
        Err(E::Checksum)
    }
}
/// The identifier as the validator reads it: separators removed (removes spaces only, because "-"
/// is a century sign); nothing else is touched.
///
/// [`validate`] calls this first, and [`SuomiHenkilotunnus`] stores its result. It never fails and never
/// panics: validation, not normalization, decides whether the value is acceptable. Applying it
/// twice gives the same result as applying it once.
///
/// # Examples
///
/// ```
/// assert_eq!(suomi_henkilotunnus::compact("131052-308T"), "131052-308T");
/// ```
#[must_use]
pub fn compact(value: &str) -> String {
    // Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    value.replace(' ', "")
}

// ---------------------------------------------------------------------------------------------
// Private helpers. Each identifier crate carries its own copy of the helpers it uses, so the
// crates share no code and have no dependencies.

/// True when `s` is non-empty and every character is an ASCII digit.
fn is_digits(s: &str) -> bool {
    !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit())
}

/// The decimal value of an all-digit string; long input saturates.
fn number(s: &str) -> u64 {
    s.bytes().fold(0u64, |n, b| {
        n.saturating_mul(10)
            .saturating_add(u64::from(b.wrapping_sub(b'0')))
    })
}

/// The decimal value of a short all-digit field (a day, a month, a year).
fn field(s: &str) -> u32 {
    u32::try_from(number(s)).unwrap_or(u32::MAX)
}

/// True when year, month (1 to 12) and day name a real calendar day; the year is a full year.
fn is_calendar_date(year: u32, month: u32, day: u32) -> bool {
    let leap = (year.is_multiple_of(4) && !year.is_multiple_of(100)) || year.is_multiple_of(400);
    let last = match month {
        1 | 3 | 5 | 7 | 8 | 10 | 12 => 31,
        4 | 6 | 9 | 11 => 30,
        2 if leap => 29,
        2 => 28,
        _ => return false,
    };
    (1..=last).contains(&day)
}

/// The README's code examples, compiled and run as doctests so that the README cannot drift
/// from the code.
#[cfg(doctest)]
#[doc = include_str!("../README.md")]
pub struct ReadmeDoctests;

#[cfg(test)]
mod tests {
    use super::*;

    /// The documented example is valid, and every constructor agrees with `validate`.
    #[test]
    fn example_is_valid() {
        assert_eq!(validate("131052-308T"), Ok(()));
        assert!(is_valid("131052-308T"));
        let id = SuomiHenkilotunnus::parse("131052-308T").unwrap();
        assert_eq!(id.as_str(), compact("131052-308T"));
        assert_eq!(id.as_str(), "131052-308T");
        assert_eq!(id.to_string(), id.as_ref());
        assert_eq!(SuomiHenkilotunnus::try_from("131052-308T"), Ok(id.clone()));
        assert_eq!("131052-308T".parse::<SuomiHenkilotunnus>(), Ok(id.clone()));
        assert_eq!(id.into_string(), compact("131052-308T"));
    }

    /// Every worked example in the spec gives the documented result.
    #[test]
    fn worked_examples() {
        assert_eq!(validate("131052-308T"), Ok(()));
        assert_eq!(validate("131052-308U"), Err(E::Checksum));
        assert_eq!(validate("311152-308T"), Err(E::Date));
        assert_eq!(validate("131052-001T"), Err(E::Structure));
        assert_eq!(validate("131052-308"), Err(E::Length));
        assert_eq!(validate("131052x308T"), Err(E::Characters));
        assert_eq!(validate("131052-308t"), Err(E::Characters));
        assert_eq!(validate("311280-888Y"), Ok(()));
        assert_eq!(validate("131052+308T"), Ok(()));
        assert_eq!(validate("131052U308T"), Ok(()));
        assert_eq!(validate("290200A002C"), Ok(()));
        assert_eq!(validate("290200+002C"), Err(E::Date));
        assert_eq!(validate("131052-001B"), Err(E::Structure));
        assert_eq!(validate("131052-900T"), Err(E::Structure));
        assert_eq!(validate("131052-308A"), Err(E::Checksum));
        assert_eq!(validate("§31052-308T"), Err(E::Characters));
    }

    /// Invariant: `compact` is idempotent, and validating a value or its compact form agrees.
    #[test]
    fn compact_is_idempotent() {
        for (value, _) in WORKED {
            let once = compact(value);
            assert_eq!(compact(&once), once);
            assert_eq!(validate(value), validate(&once));
        }
    }

    /// Invariant: validation is total. No input panics, including multi-byte characters at
    /// every position and strings of every length up to well past the identifier's.
    #[test]
    fn never_panics() {
        let example: Vec<char> = "131052-308T".chars().collect();
        for i in 0..example.len() {
            for replacement in ['é', '€', '𝟘', '\u{0}', 'a', 'Z', '-', ' '] {
                let mut chars = example.clone();
                chars[i] = replacement;
                let value: String = chars.iter().collect();
                let _ = validate(&value);
                let _ = compact(&value);
            }
        }
        // A two-byte character in place of two one-byte characters keeps the byte length the
        // same, which catches a validator that checks the length in bytes and then slices.
        for i in 0..example.len().saturating_sub(1) {
            for replacement in ['é', 'ß', 'Ñ'] {
                let mut chars = example.clone();
                chars[i] = replacement;
                chars.remove(i + 1);
                let _ = validate(&chars.iter().collect::<String>());
            }
        }
        for n in 0..40 {
            for c in ['0', '9', 'A', 'é', '€', '§'] {
                let _ = validate(&c.to_string().repeat(n));
            }
        }
    }

    /// Invariant: an `Error` displays as a fixed description and never echoes the input.
    #[test]
    fn errors_do_not_echo_input() {
        let error = validate("§31052-308T").unwrap_err();
        assert_eq!(error, E::Characters);
        assert!(!error.to_string().contains('§'));
        assert_eq!(
            E::Checksum.to_string(),
            "the check digit or check letter does not match"
        );
    }

    /// The worked examples, shared by the tests above.
    const WORKED: &[(&str, Result<(), Error>)] = &[
        ("131052-308T", Ok(())),
        ("131052-308U", Err(Error::Checksum)),
        ("311152-308T", Err(Error::Date)),
        ("131052-001T", Err(Error::Structure)),
        ("131052-308", Err(Error::Length)),
        ("131052x308T", Err(Error::Characters)),
        ("131052-308t", Err(Error::Characters)),
        ("311280-888Y", Ok(())),
        ("131052+308T", Ok(())),
        ("131052U308T", Ok(())),
        ("290200A002C", Ok(())),
        ("290200+002C", Err(Error::Date)),
        ("131052-001B", Err(Error::Structure)),
        ("131052-900T", Err(Error::Structure)),
        ("131052-308A", Err(Error::Checksum)),
        ("§31052-308T", Err(Error::Characters)),
    ];

    /// The `WORKED` table and the assertions in `worked_examples` agree.
    #[test]
    fn worked_table() {
        for (value, expected) in WORKED {
            assert_eq!(validate(value), *expected, "{value}");
        }
    }

    #[test]
    fn covers_prose_example() {
        assert_eq!(validate("311280-888Y"), Ok(()));
    }

    #[test]
    fn checks_century_signs_serial_and_leap_year() {
        assert_eq!(validate("131052+308T"), Ok(()));
        assert_eq!(validate("131052U308T"), Ok(()));
        assert_eq!(validate("290200A002C"), Ok(()));
        assert_eq!(validate("290200+002C"), Err(E::Date));
        assert_eq!(validate("131052-001B"), Err(E::Structure));
        assert_eq!(validate("131052-900T"), Err(E::Structure));
        assert_eq!(validate("131052-308A"), Err(E::Checksum));
    }
}
