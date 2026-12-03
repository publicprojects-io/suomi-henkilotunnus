// Package suomi_henkilotunnus validates the Personal Identity Code (HETU) of Finland (Henkilötunnus
// (HETU)).
//
// Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+
// for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males and
// even for females; for people born in Finland the range is 002–899), and Q is the check character
// (a digit or letter from a defined alphabet). Example: 311280-888Y.
//
// DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
// three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
// number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing
// is re-cased.
//
// The rules are tried in order and the first one broken is reported:
//
//   - Characters: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
//   - Length: too few or too many characters once separators are removed.
//   - Date: the embedded date of birth is not a real calendar date.
//   - Structure: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
//   - Checksum: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
//
// Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
// that passes is well formed; it does not prove that the identifier was issued.
//
// This module is the Go twin of the Rust crate suomi-henkilotunnus: same rules, same error kinds,
// same worked examples. The contract is in spec/index.md.
package suomi_henkilotunnus

// ErrorKind is why an identifier failed validation: which rule it broke. It implements error,
// and its message never contains any part of the input, so it is safe to log. The kinds are the
// same in every identifier module of this family, and match the Rust crates' Error variants.
type ErrorKind int

// none is the internal "no rule broken" result of the validator; Validate turns it into nil.
const none ErrorKind = -1

const (
	// Characters: Characters that cannot appear in this identifier. For this identifier: a character
	// outside the identifier's alphabet, such as a letter where only digits belong, a lower-case
	// letter, or a symbol.
	Characters ErrorKind = iota

	// Length: The wrong number of characters. For this identifier: too few or too many characters once
	// separators are removed.
	Length

	// Checksum: The check digit or check letter does not match. For this identifier: the check digit
	// or check letter does not match the rest of the number, which usually means a typing mistake.
	Checksum

	// Date: An embedded date of birth that is not a real calendar date. For this identifier: the
	// embedded date of birth is not a real calendar date.
	Date

	// Structure: Another structural rule of the scheme (an unassigned prefix, a reserved block, an
	// impossible serial). For this identifier: a rule of the scheme is broken, such as an unassigned
	// prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
	Structure
)

// Error returns a short lower-case description of the rule, the same text as the Rust crate's
// Display. It never contains any part of the input.
func (k ErrorKind) Error() string {
	switch k {
	case Characters:
		return "characters that cannot appear in this identifier"
	case Length:
		return "the wrong number of characters"
	case Checksum:
		return "the check digit or check letter does not match"
	case Date:
		return "an embedded date that is not a real calendar date"
	case Structure:
		return "a structural rule of the scheme is broken"
	}
	return "unknown error kind"
}

// String returns the kind's name, such as "Checksum".
func (k ErrorKind) String() string {
	switch k {
	case Characters:
		return "Characters"
	case Length:
		return "Length"
	case Checksum:
		return "Checksum"
	case Date:
		return "Date"
	case Structure:
		return "Structure"
	}
	return "ErrorKind(?)"
}

// Validate validates a Personal Identity Code (HETU) (Finland). The value is first reduced to its
// Compact form; the rules then run in order and the first one broken is returned as an ErrorKind.
// It returns nil when every rule passes. A passing value is well formed; it is not proof that the
// identifier was issued.
func Validate(value string) error {
	// Separators are removed first, then the identifier's own rules run on what remains.
	if k := validateCompact(compactUnchecked(value)); k != none {
		return k
	}
	return nil
}

// IsValid reports whether Validate accepts the identifier.
func IsValid(value string) bool {
	return Validate(value) == nil
}

// Compact returns the form that is validated and stored. The identifier as the validator reads it:
// separators removed (removes spaces only, because "-" is a century sign); nothing else is touched.
// It never fails: validation, not normalization, decides whether a value is acceptable. Applying it
// twice gives the same result as applying it once.
func Compact(value string) string {
	return compactUnchecked(value)
}

// SuomiHenkilotunnus is a Personal Identity Code (HETU) (Finland) that has passed Validate, held in
// its Compact form. Make one with Parse; two spellings of one identifier give equal values. The
// zero value holds an empty string and was never validated.
type SuomiHenkilotunnus struct {
	value string
}

// Parse validates the identifier and keeps its Compact form. The error, when not nil, is the
// ErrorKind of the first rule broken.
func Parse(value string) (SuomiHenkilotunnus, error) {
	normalized := compactUnchecked(value)
	if k := validateCompact(normalized); k != none {
		return SuomiHenkilotunnus{}, k
	}
	return SuomiHenkilotunnus{value: normalized}, nil
}

// String returns the Compact form, without separators.
func (id SuomiHenkilotunnus) String() string {
	return id.value
}

// MarshalText returns the Compact form, so encoding/json writes the identifier as a string.
func (id SuomiHenkilotunnus) MarshalText() ([]byte, error) {
	return []byte(id.value), nil
}

// UnmarshalText validates the text as Parse does.
func (id *SuomiHenkilotunnus) UnmarshalText(text []byte) error {
	parsed, err := Parse(string(text))
	if err != nil {
		return err
	}
	*id = parsed
	return nil
}

// ---------------------------------------------------------------------------------------------
// The validator. It receives the compact form and applies the scheme's rules in order,
// returning the first rule broken, or none when every rule passes. It returns exactly what the
// Rust crate's validator returns for the same input.

func validateCompact(s string) ErrorKind {
	// Work on bytes so single positions can be matched directly.
	ascii := true
	for i := 0; i < len(s); i++ {
		if s[i] >= 0x80 {
			ascii = false
		}
	}
	// Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
	// sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
	// digits (individual number); position 11 a digit or upper-case check character.
	shape := ascii &&
		len(s) == 11 &&
		isDigits(s[0:6]) &&
		(s[6] == '+' || s[6] == '-' || (s[6] >= 'A' && s[6] <= 'F') || (s[6] >= 'U' && s[6] <= 'Y')) &&
		isDigits(s[7:10]) &&
		((s[10] >= '0' && s[10] <= '9') || (s[10] >= 'A' && s[10] <= 'Z'))
	// A string of the right length (in characters) has a wrong character somewhere, so it is
	// reported as Characters; any other length is Length.
	if !shape {
		n := 0
		for range s {
			n++
		}
		if n == 11 {
			return Characters
		}
		return Length
	}
	// The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
	century := 1900
	if s[6] == '+' {
		century = 1800
	} else if s[6] >= 'A' && s[6] <= 'F' {
		century = 2000
	}
	// Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
	if !isCalendarDate(century+field(s[4:6]), field(s[2:4]), field(s[0:2])) {
		return Date
	}
	// Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
	// even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
	serial := field(s[7:10])
	if serial < 2 || serial > 899 {
		return Structure
	}
	// The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
	// sign left out.
	n := number(s[0:6] + s[7:10])
	// The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
	// are left out because they are easily confused with other characters.
	table := "0123456789ABCDEFHJKLMNPRSTUVWXY"
	// The remainder modulo 31 picks the character (it is always below 31).
	// Position 11 must be that character; otherwise Checksum.
	if table[n%31] == s[10] {
		return none
	}
	return Checksum
}

func compactUnchecked(value string) string {
	// Only spaces are removed: "-" and "+" are century signs and must stay in the value.
	out := make([]byte, 0, len(value))
	for i := 0; i < len(value); i++ {
		if value[i] != ' ' {
			out = append(out, value[i])
		}
	}
	return string(out)
}

// ---------------------------------------------------------------------------------------------
// Private helpers. Each identifier module carries its own copy of the helpers it uses, so the
// modules share no code and have no dependencies.

// isDigits reports whether s is non-empty and every byte is an ASCII digit.
func isDigits(s string) bool {
	if len(s) == 0 {
		return false
	}
	for i := 0; i < len(s); i++ {
		if s[i] < '0' || s[i] > '9' {
			return false
		}
	}
	return true
}

// number returns the decimal value of an all-digit string; a value too large saturates at MaxUint64.
func number(s string) uint64 {
	const maxUint64 = ^uint64(0)
	var n uint64
	for i := 0; i < len(s); i++ {
		d := uint64(s[i] - '0')
		if n > (maxUint64-d)/10 {
			n = maxUint64
		} else {
			n = n*10 + d
		}
	}
	return n
}

// field returns the decimal value of a short all-digit field (a day, a month, a year); saturates at MaxInt32.
func field(s string) int {
	const maxInt32 = 1<<31 - 1
	n := number(s)
	if n > maxInt32 {
		return maxInt32
	}
	return int(n)
}

// isCalendarDate reports whether year, month (1 to 12) and day name a real calendar day; the
// year is a full year.
func isCalendarDate(year, month, day int) bool {
	leap := (year%4 == 0 && year%100 != 0) || year%400 == 0
	last := 0
	switch month {
	case 1, 3, 5, 7, 8, 10, 12:
		last = 31
	case 4, 6, 9, 11:
		last = 30
	case 2:
		if leap {
			last = 29
		} else {
			last = 28
		}
	}
	return day >= 1 && day <= last
}
