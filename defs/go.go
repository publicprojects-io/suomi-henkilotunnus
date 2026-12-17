// ==== suomi-henkilotunnus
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
// TESTS
func TestCoversProseExample(t *testing.T) {
	expect(t, "311280-888Y", none)
}

func TestChecksCenturySignsSerialAndLeapYear(t *testing.T) {
	expect(t, "131052+308T", none)
	expect(t, "131052U308T", none)
	expect(t, "290200A002C", none)
	expect(t, "290200+002C", Date)
	expect(t, "131052-001B", Structure)
	expect(t, "131052-900T", Structure)
	expect(t, "131052-308A", Checksum)
}
