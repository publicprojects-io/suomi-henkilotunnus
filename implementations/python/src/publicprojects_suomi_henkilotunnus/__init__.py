"""
Validate the Personal Identity Code (HETU) of Finland (Henkilötunnus (HETU)).

Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+ for
1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males and even
for females; for people born in Finland the range is 002–899), and Q is the check character (a digit
or letter from a defined alphabet). Example: 311280-888Y.

DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing is
re-cased.

The rules are tried in order and the first one broken is reported:

- ``CHARACTERS``: a character outside the identifier's alphabet, such as a letter where only digits
  belong, a lower-case letter, or a symbol.
- ``LENGTH``: too few or too many characters once separators are removed.
- ``DATE``: the embedded date of birth is not a real calendar date.
- ``STRUCTURE``: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a
  region code that does not exist, or a serial that is never issued.
- ``CHECKSUM``: the check digit or check letter does not match the rest of the number, which usually
  means a typing mistake.

Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
that passes is well formed; it does not prove that the identifier was issued.

Example::

    from publicprojects_suomi_henkilotunnus import (
        SuomiHenkilotunnus,
        validate,
    )

    validate("131052-308T")  # None
    number = SuomiHenkilotunnus.parse("131052-308T")
    number.value  # "131052-308T"

This package is the Python twin of the Rust crate suomi-henkilotunnus: same rules, same error kinds,
same worked examples. The contract is in spec/index.md.
"""

from __future__ import annotations

import enum
import functools
from typing import final

__all__ = [
    "ErrorKind",
    "IdentifierError",
    "SuomiHenkilotunnus",
    "compact",
    "is_valid",
    "validate",
]

__version__ = "0.1.0"


class ErrorKind(enum.Enum):
    """
    Why an identifier failed validation: which rule it broke.

    :func:`validate` reports the first rule broken. The members are the same in every
    identifier package of this family, and match the Rust crates' ``Error`` variants; a
    member's value is the Rust variant name. A member carries no part of the rejected input,
    so it is safe to log.
    """

    #: Characters that cannot appear in this identifier. For this identifier: a character outside
    #: the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or
    #: a symbol.
    CHARACTERS = "Characters"

    #: The wrong number of characters. For this identifier: too few or too many characters once
    #: separators are removed.
    LENGTH = "Length"

    #: The check digit or check letter does not match. For this identifier: the check digit or check
    #: letter does not match the rest of the number, which usually means a typing mistake.
    CHECKSUM = "Checksum"

    #: An embedded date of birth that is not a real calendar date. For this identifier: the embedded
    #: date of birth is not a real calendar date.
    DATE = "Date"

    #: Another structural rule of the scheme (an unassigned prefix, a reserved block, an impossible
    #: serial). For this identifier: a rule of the scheme is broken, such as an unassigned prefix, a
    #: reserved block, a region code that does not exist, or a serial that is never issued.
    STRUCTURE = "Structure"

    @property
    def description(self) -> str:
        """
        A short lower-case description of the rule, the same text as the Rust crate's
        ``Display``. It never contains any part of the input.
        """
        return _DESCRIPTIONS[self]


_DESCRIPTIONS: dict[ErrorKind, str] = {
    ErrorKind.CHARACTERS: "characters that cannot appear in this identifier",
    ErrorKind.LENGTH: "the wrong number of characters",
    ErrorKind.CHECKSUM: "the check digit or check letter does not match",
    ErrorKind.DATE: "an embedded date that is not a real calendar date",
    ErrorKind.STRUCTURE: "a structural rule of the scheme is broken",
}


class IdentifierError(ValueError):
    """
    Raised by :meth:`SuomiHenkilotunnus.parse` for a value that :func:`validate` rejects.

    Its :attr:`kind` names the rule broken and its message is that rule's
    :attr:`ErrorKind.description`; neither contains any part of the input, so it is safe to log.
    """

    kind: ErrorKind
    """The rule the value broke."""

    def __init__(self, kind: ErrorKind) -> None:
        super().__init__(kind.description)
        self.kind = kind

    def __reduce__(self) -> tuple[type[IdentifierError], tuple[ErrorKind]]:
        return (IdentifierError, (self.kind,))


def _require_str(value: object) -> None:
    """Raise TypeError for a value that is not a string, without echoing the value."""
    if not isinstance(value, str):
        raise TypeError(f"expected str, got {type(value).__name__}")


def validate(value: str) -> ErrorKind | None:
    """
    Validate a Personal Identity Code (HETU) (Finland). The value is first reduced to its compact
    form; the rules then run in order and the first one broken is returned.

    Returns None when every rule passes. A passing value is well formed; it is not proof that
    the identifier was issued.

    :raises TypeError: if ``value`` is not a ``str``.
    """
    _require_str(value)
    # Separators are removed first, then the identifier's own rules run on what remains.
    return _validate_compact(_compact_unchecked(value))


def is_valid(value: str) -> bool:
    """
    True when :func:`validate` accepts the identifier.

    :raises TypeError: if ``value`` is not a ``str``.
    """
    return validate(value) is None


def compact(value: str) -> str:
    """
    The identifier as the validator reads it: separators removed (removes spaces only, because "-"
    is a century sign); nothing else is touched.

    :func:`validate` calls this first, and :class:`SuomiHenkilotunnus` stores its result. It never
    fails on a string: validation, not normalization, decides whether a value is acceptable.
    Applying it twice gives the same result as applying it once.

    :raises TypeError: if ``value`` is not a ``str``.
    """
    _require_str(value)
    return _compact_unchecked(value)


@final
@functools.total_ordering
class SuomiHenkilotunnus:
    """
    A Personal Identity Code (HETU) (Finland) that has passed validate, held in its compact form.

    DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
    three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
    number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing
    is re-cased.

    Constructing one validates first (``SuomiHenkilotunnus(value)`` and :meth:`parse` raise
    :class:`IdentifierError`; :meth:`try_parse` returns None), so holding one proves the value is
    well formed. Instances are immutable. Equality, hashing and ordering use the compact form, so
    two spellings of the same identifier are equal.
    """

    __slots__ = ("_value",)

    _value: str

    def __init__(self, value: str) -> None:
        """
        Validate ``value`` and keep its compact form.

        :raises IdentifierError: naming the first rule broken.
        :raises TypeError: if ``value`` is not a ``str``.
        """
        kind = validate(value)
        if kind is not None:
            raise IdentifierError(kind)
        object.__setattr__(self, "_value", _compact_unchecked(value))

    @classmethod
    def parse(cls, value: str) -> SuomiHenkilotunnus:
        """
        Validate the identifier and keep its compact form.

        :raises IdentifierError: naming the first rule broken.
        :raises TypeError: if ``value`` is not a ``str``.
        """
        return cls(value)

    @classmethod
    def try_parse(cls, value: str) -> SuomiHenkilotunnus | None:
        """
        Like :meth:`parse`, but return None instead of raising for an invalid value.

        :raises TypeError: if ``value`` is not a ``str``.
        """
        return cls(value) if is_valid(value) else None

    @property
    def value(self) -> str:
        """The identifier in its compact form."""
        return self._value

    def __str__(self) -> str:
        """The compact form, without separators."""
        return self._value

    def __repr__(self) -> str:
        return f"SuomiHenkilotunnus({self._value!r})"

    def __eq__(self, other: object) -> bool:
        """True when both hold the same compact form."""
        if not isinstance(other, SuomiHenkilotunnus):
            return NotImplemented
        return self._value == other._value

    def __lt__(self, other: object) -> bool:
        """Orders by the compact form."""
        if not isinstance(other, SuomiHenkilotunnus):
            return NotImplemented
        return self._value < other._value

    def __hash__(self) -> int:
        return hash(self._value)

    def __setattr__(self, name: str, value: object) -> None:
        raise AttributeError("SuomiHenkilotunnus is immutable")

    def __delattr__(self, name: str) -> None:
        raise AttributeError("SuomiHenkilotunnus is immutable")

    def __reduce__(self) -> tuple[type[SuomiHenkilotunnus], tuple[str]]:
        return (SuomiHenkilotunnus, (self._value,))


# ---------------------------------------------------------------------------------------------
# The validator. It receives the compact form and applies the scheme's rules in order,
# returning the first rule broken, or None when every rule passes. It returns exactly what the
# Rust crate's validator returns for the same input.


def _validate_compact(s: str) -> ErrorKind | None:
    # Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    # sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    # digits (individual number); position 11 a digit or upper-case check character. The
    # ASCII test comes first, so after it len(s) is the byte length and s[i] a single byte.
    shape = (
        s.isascii()
        and len(s) == 11
        and _is_digits(s[0:6])
        and (s[6] in "+-" or "A" <= s[6] <= "F" or "U" <= s[6] <= "Y")
        and _is_digits(s[7:10])
        and ("0" <= s[10] <= "9" or "A" <= s[10] <= "Z")
    )
    # A string of the right length (in characters) has a wrong character somewhere, so it is
    # reported as Characters; any other length is Length.
    if not shape:
        return ErrorKind.CHARACTERS if len(s) == 11 else ErrorKind.LENGTH
    # The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
    if s[6] == "+":
        century = 1800
    elif "A" <= s[6] <= "F":
        century = 2000
    else:
        century = 1900
    # Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
    if not _is_calendar_date(century + _field(s[4:6]), _field(s[2:4]), _field(s[0:2])):
        return ErrorKind.DATE
    # Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
    # even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
    serial = _field(s[7:10])
    if not 2 <= serial <= 899:
        return ErrorKind.STRUCTURE
    # The check is computed on the nine digits DDMMYYZZZ read as one number, with the century
    # sign left out.
    n = _number(s[0:6] + s[7:10])
    # The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z, which
    # are left out because they are easily confused with other characters.
    table = "0123456789ABCDEFHJKLMNPRSTUVWXY"
    # The remainder modulo 31 picks the character (it is always below 31).
    # Position 11 must be that character; otherwise Checksum.
    return None if table[n % 31] == s[10] else ErrorKind.CHECKSUM


def _compact_unchecked(value: str) -> str:
    # Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    return value.replace(" ", "")


# ---------------------------------------------------------------------------------------------
# Private helpers. Each identifier package carries its own copy of the helpers it uses, so the
# packages share no code and have no dependencies.


def _is_digits(s: str) -> bool:
    """True when ``s`` is non-empty and every character is an ASCII digit."""
    return s != "" and all("0" <= c <= "9" for c in s)


def _number(s: str) -> int:
    """The decimal value of an all-digit string; a value too large for a Rust u64 saturates,
    as the Rust twin's does."""
    n = 0
    for c in s:
        n = min(n * 10 + (ord(c) - 48), 18446744073709551615)
    return n


def _field(s: str) -> int:
    """The decimal value of a short all-digit field (a day, a month, a year); saturates at the
    largest Rust u32, as the Rust twin's does."""
    return min(_number(s), 4294967295)


def _is_calendar_date(year: int, month: int, day: int) -> bool:
    """True when year, month (1 to 12) and day name a real calendar day; the year is a full
    year."""
    leap = (year % 4 == 0 and year % 100 != 0) or year % 400 == 0
    if month in (1, 3, 5, 7, 8, 10, 12):
        last = 31
    elif month in (4, 6, 9, 11):
        last = 30
    elif month == 2:
        last = 29 if leap else 28
    else:
        return False
    return 1 <= day <= last
