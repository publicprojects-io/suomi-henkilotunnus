"""
Tests for publicprojects_suomi_henkilotunnus.

The contract in spec/index.md, the worked examples, and the scheme's own cases.
"""

from __future__ import annotations

import copy
import pickle

import pytest

from publicprojects_suomi_henkilotunnus import (
    ErrorKind,
    IdentifierError,
    SuomiHenkilotunnus,
    compact,
    is_valid,
    validate,
)

# Every worked example in spec/index.md, with its documented result (None when valid).
WORKED: list[tuple[str, ErrorKind | None]] = [
    ("131052-308T", None),
    ("131052-308U", ErrorKind.CHECKSUM),
    ("311152-308T", ErrorKind.DATE),
    ("131052-001T", ErrorKind.STRUCTURE),
    ("131052-308", ErrorKind.LENGTH),
    ("131052x308T", ErrorKind.CHARACTERS),
    ("131052-308t", ErrorKind.CHARACTERS),
    ("311280-888Y", None),
    ("131052+308T", None),
    ("131052U308T", None),
    ("290200A002C", None),
    ("290200+002C", ErrorKind.DATE),
    ("131052-001B", ErrorKind.STRUCTURE),
    ("131052-900T", ErrorKind.STRUCTURE),
    ("131052-308A", ErrorKind.CHECKSUM),
    ("\u00a731052-308T", ErrorKind.CHARACTERS),
]


def expect(value: str, expected: ErrorKind | None) -> None:
    """Assert the result of validate for one value; None means valid."""
    assert validate(value) is expected, value


def test_example_is_valid_and_every_constructor_agrees() -> None:
    expect("131052-308T", None)
    assert is_valid("131052-308T")
    number = SuomiHenkilotunnus.parse("131052-308T")
    assert number.value == compact("131052-308T") == "131052-308T"
    assert str(number) == number.value
    assert SuomiHenkilotunnus("131052-308T") == number
    assert SuomiHenkilotunnus.try_parse("131052-308T") == number
    assert hash(SuomiHenkilotunnus.parse(compact("131052-308T"))) == hash(number)
    assert not number < SuomiHenkilotunnus.parse("131052-308T")
    assert {number, SuomiHenkilotunnus.parse("131052-308T")} == {number}
    assert repr(number) == f"SuomiHenkilotunnus({number.value!r})"


def test_values_are_immutable_and_copyable() -> None:
    number = SuomiHenkilotunnus.parse("131052-308T")
    with pytest.raises(AttributeError):
        number.value = "0"  # type: ignore[misc]
    with pytest.raises(AttributeError):
        del number._value
    assert pickle.loads(pickle.dumps(number)) == number
    assert copy.deepcopy(number) == number
    error = IdentifierError(ErrorKind.CHECKSUM)
    assert pickle.loads(pickle.dumps(error)).kind is ErrorKind.CHECKSUM


@pytest.mark.parametrize(("value", "expected"), WORKED)
def test_worked_examples(value: str, expected: ErrorKind | None) -> None:
    expect(value, expected)
    assert is_valid(value) == (expected is None)
    if expected is None:
        assert SuomiHenkilotunnus.parse(value).value == compact(value)
    else:
        with pytest.raises(IdentifierError) as raised:
            SuomiHenkilotunnus.parse(value)
        assert raised.value.kind is expected
        assert SuomiHenkilotunnus.try_parse(value) is None


@pytest.mark.parametrize(("value", "expected"), WORKED)
def test_compact_is_idempotent(value: str, expected: ErrorKind | None) -> None:
    once = compact(value)
    assert compact(once) == once
    expect(once, expected)


def test_validation_is_total() -> None:
    chars = list("131052-308T")
    for i in range(len(chars)):
        for replacement in ["\u00e9", "\u20ac", "\U0001d7d8", "\x00", "a", "Z", "-", " "]:
            value = "".join([*chars[:i], replacement, *chars[i + 1 :]])
            assert validate(value) in (None, *ErrorKind)
            assert isinstance(compact(value), str)
    for i in range(len(chars) - 1):
        for replacement in ["\u00e9", "\u00df", "\u00d1", "\U0001d7d8"]:
            value = "".join([*chars[:i], replacement, *chars[i + 2 :]])
            assert validate(value) in (None, *ErrorKind)
    for n in range(40):
        for c in ["0", "9", "A", "\u00e9", "\u20ac", "\u00a7"]:
            assert validate(c * n) in (None, *ErrorKind)
    # Lone surrogates are str values too.
    assert validate("\ud800\udfff") in (None, *ErrorKind)


def test_non_strings_are_programming_errors() -> None:
    for wrong in [None, 9434765919, b"bytes", ["list"]]:
        with pytest.raises(TypeError):
            validate(wrong)  # type: ignore[arg-type]
        with pytest.raises(TypeError):
            is_valid(wrong)  # type: ignore[arg-type]
        with pytest.raises(TypeError):
            compact(wrong)  # type: ignore[arg-type]
        with pytest.raises(TypeError):
            SuomiHenkilotunnus.parse(wrong)  # type: ignore[arg-type]
        with pytest.raises(TypeError):
            SuomiHenkilotunnus.try_parse(wrong)  # type: ignore[arg-type]


def test_errors_name_the_rule_and_never_echo_the_input() -> None:
    expect("\u00a731052-308T", ErrorKind.CHARACTERS)
    with pytest.raises(IdentifierError) as raised:
        SuomiHenkilotunnus.parse("\u00a731052-308T")
    assert raised.value.kind is ErrorKind.CHARACTERS
    assert str(raised.value) == ErrorKind.CHARACTERS.description
    assert "\u00a7" not in str(raised.value)
    assert "\u00a7" not in repr(raised.value)
    assert isinstance(raised.value, ValueError)
    assert ErrorKind.CHECKSUM.description == "the check digit or check letter does not match"
    assert list(ErrorKind) == [
        ErrorKind.CHARACTERS,
        ErrorKind.LENGTH,
        ErrorKind.CHECKSUM,
        ErrorKind.DATE,
        ErrorKind.STRUCTURE,
    ]
    assert [kind.value for kind in ErrorKind] == [
        "Characters",
        "Length",
        "Checksum",
        "Date",
        "Structure",
    ]


# Scheme-specific cases, ported from the Rust crate's tests.


def test_covers_prose_example() -> None:
    expect("311280-888Y", None)


def test_checks_century_signs_serial_and_leap_year() -> None:
    expect("131052+308T", None)
    expect("131052U308T", None)
    expect("290200A002C", None)
    expect("290200+002C", ErrorKind.DATE)
    expect("131052-001B", ErrorKind.STRUCTURE)
    expect("131052-900T", ErrorKind.STRUCTURE)
    expect("131052-308A", ErrorKind.CHECKSUM)
