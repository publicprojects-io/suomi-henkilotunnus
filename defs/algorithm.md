## Steps

The input `s` is the compact form of the value as produced by the custom normalization below
(see also [Normalization](format.md#normalization)).

1. **Shape.** All of the following must hold: `s` is entirely ASCII; `len(s)` is 11;
   `s[0..6]` are digits (`is_digits`); `s[6]` is `+`, `-`, `A` to `F` or `U` to `Y`; `s[7..10]`
   are digits; `s[10]` is a digit or an upper-case letter. If any fails, report `Characters`
   when `s` has exactly 11 characters (Unicode scalar values, not bytes), otherwise report
   `Length`.
2. **Century.** From `s[6]`: `+` gives 1800, `A` to `F` give 2000, `-` and `U` to `Y` give 1900.
3. **Date.** `is_calendar_date(century + field(s[4..6]), field(s[2..4]), field(s[0..2]))`
   (year, month, day from DDMMYY) must hold, else report `Date`.
4. **Individual number.** `serial = field(s[7..10])` must be 2 to 899, else report
   `Structure`.
5. **Check character.** `n = number(s[0..6] + s[7..10])` (the nine digits DDMMYYZZZ, the
   century sign left out). The character at index `n mod 31` of
   `0123456789ABCDEFHJKLMNPRSTUVWXY` must equal `s[10]`, else report `Checksum`.
6. Accept.

## Pseudocode

```text
function validate_compact(s):
    shape = is_ascii(s)
            and len(s) == 11
            and is_digits(s[0..6])
            and s[6] in "+-ABCDEFUVWXY"
            and is_digits(s[7..10])
            and (s[10] is an ASCII digit or s[10] is in "A".."Z")
    if not shape:
        if char_count(s) == 11:
            report Characters                                  # Characters
        report Length                                          # Length
    if s[6] == "+": century = 1800
    else if s[6] in "ABCDEF": century = 2000
    else: century = 1900
    if not is_calendar_date(century + field(s[4..6]), field(s[2..4]), field(s[0..2])):
        report Date                                            # Date
    serial = field(s[7..10])
    if not (2 <= serial <= 899):
        report Structure                                       # Structure
    n = number(s[0..6] + s[7..10])
    table = "0123456789ABCDEFHJKLMNPRSTUVWXY"
    if table[n mod 31] != s[10]:
        report Checksum                                        # Checksum
    accept
```

`char_count(s)` is the number of characters (Unicode scalar values) of `s`, not bytes.

## Custom normalization

`compact(value)` replaces the default rule: it removes every space and nothing else. `-` and
`+` are century signs and stay; dots and slashes are not removed; letters are not re-cased.

```text
function compact(value):
    return value with every " " removed
```

## Notes

- Which error a malformed value gets depends only on its character count: 11 characters with
  anything wrong (a non-ASCII character such as `é`, a lower-case check letter, a letter in the
  date, a bad century sign) is `Characters`; any other count is `Length`, even when the
  characters are also wrong. The empty string is `Length`.
- The date is checked before the individual number, so a value with both an impossible date
  and serial `000` is `Date`.
- Individual numbers 000, 001 and 900-999 are `Structure`.
- The check table has 31 characters: the digits and A-Y without G, I, O, Q and Z. Index:
  0-9 are `0`-`9`, 10 `A`, 11 `B`, 12 `C`, 13 `D`, 14 `E`, 15 `F`, 16 `H`, 17 `J`, 18 `K`,
  19 `L`, 20 `M`, 21 `N`, 22 `P`, 23 `R`, 24 `S`, 25 `T`, 26 `U`, 27 `V`, 28 `W`, 29 `X`,
  30 `Y`.
