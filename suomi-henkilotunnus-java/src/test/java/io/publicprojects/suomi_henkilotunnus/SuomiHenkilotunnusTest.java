package io.publicprojects.suomi_henkilotunnus;

import static io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus.*;
import static org.junit.jupiter.api.Assertions.*;

import java.util.Arrays;
import java.util.List;
import java.util.Optional;
import java.util.stream.Stream;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.MethodSource;

class SuomiHenkilotunnusTest {
    /** Every worked example in spec/index.md, with its documented result (null when valid). */
    static Stream<Object[]> worked() {
        return Stream.of(
            new Object[] {"131052-308T", null},
            new Object[] {"131052-308U", ErrorKind.CHECKSUM},
            new Object[] {"311152-308T", ErrorKind.DATE},
            new Object[] {"131052-001T", ErrorKind.STRUCTURE},
            new Object[] {"131052-308", ErrorKind.LENGTH},
            new Object[] {"131052x308T", ErrorKind.CHARACTERS},
            new Object[] {"131052-308t", ErrorKind.CHARACTERS},
            new Object[] {"311280-888Y", null},
            new Object[] {"131052+308T", null},
            new Object[] {"131052U308T", null},
            new Object[] {"290200A002C", null},
            new Object[] {"290200+002C", ErrorKind.DATE},
            new Object[] {"131052-001B", ErrorKind.STRUCTURE},
            new Object[] {"131052-900T", ErrorKind.STRUCTURE},
            new Object[] {"131052-308A", ErrorKind.CHECKSUM},
            new Object[] {"\u00a731052-308T", ErrorKind.CHARACTERS});
    }

    /** Asserts the result of validate for one value; a null expected kind means valid. */
    static void expect(String value, ErrorKind expected) {
        assertEquals(Optional.ofNullable(expected), validate(value), value);
    }

    @Test
    void exampleIsValidAndEveryConstructorAgrees() {
        expect("131052-308T", null);
        assertTrue(isValid("131052-308T"));
        SuomiHenkilotunnus id = parse("131052-308T");
        assertEquals(compact("131052-308T"), id.value());
        assertEquals("131052-308T", id.value());
        assertEquals(id.value(), id.toString());
        assertEquals(Optional.of(id), tryParse("131052-308T"));
        assertEquals(id.hashCode(), tryParse("131052-308T").orElseThrow().hashCode());
        assertEquals(0, id.compareTo(parse("131052-308T")));
    }

    @ParameterizedTest
    @MethodSource("worked")
    void workedExamples(String value, ErrorKind expected) {
        expect(value, expected);
        assertEquals(expected == null, isValid(value));
        if (expected == null) {
            assertEquals(compact(value), parse(value).value());
        } else {
            IdentifierException thrown = assertThrows(IdentifierException.class, () -> parse(value));
            assertEquals(expected, thrown.kind());
            assertTrue(tryParse(value).isEmpty());
        }
    }

    @ParameterizedTest
    @MethodSource("worked")
    void compactIsIdempotent(String value, ErrorKind expected) {
        String once = compact(value);
        assertEquals(once, compact(once));
        expect(once, expected);
    }

    @Test
    void validationIsTotal() {
        String[] chars = "131052-308T".codePoints().mapToObj(Character::toString).toArray(String[]::new);
        for (int i = 0; i < chars.length; i++) {
            for (String replacement : List.of("\u00e9", "\u20ac", "\ud835\udfd8", "\u0000", "a", "Z", "-", " ")) {
                String[] copy = chars.clone();
                copy[i] = replacement;
                String value = String.join("", copy);
                assertDoesNotThrow(() -> validate(value));
                assertDoesNotThrow(() -> compact(value));
            }
        }
        for (int i = 0; i + 1 < chars.length; i++) {
            for (String replacement : List.of("\u00e9", "\u00df", "\u00d1", "\ud835\udfd8")) {
                String value = String.join("", Arrays.copyOfRange(chars, 0, i)) + replacement
                        + String.join("", Arrays.copyOfRange(chars, i + 2, chars.length));
                assertDoesNotThrow(() -> validate(value));
            }
        }
        for (int n = 0; n < 40; n++) {
            for (String c : List.of("0", "9", "A", "\u00e9", "\u20ac", "\u00a7")) {
                String value = c.repeat(n);
                assertDoesNotThrow(() -> validate(value));
            }
        }
        assertThrows(NullPointerException.class, () -> validate(null));
        assertThrows(NullPointerException.class, () -> compact(null));
        assertThrows(NullPointerException.class, () -> parse(null));
    }

    @Test
    void errorsNameTheRuleAndNeverEchoTheInput() {
        expect("\u00a731052-308T", ErrorKind.CHARACTERS);
        IdentifierException thrown = assertThrows(IdentifierException.class, () -> parse("\u00a731052-308T"));
        assertEquals(ErrorKind.CHARACTERS, thrown.kind());
        assertEquals(ErrorKind.CHARACTERS.description(), thrown.getMessage());
        assertFalse(thrown.getMessage().contains("\u00a7"));
        assertEquals("the check digit or check letter does not match", ErrorKind.CHECKSUM.description());
        assertEquals(
                List.of(ErrorKind.CHARACTERS, ErrorKind.LENGTH, ErrorKind.CHECKSUM, ErrorKind.DATE, ErrorKind.STRUCTURE),
                List.of(ErrorKind.values()));
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    @Test
    void coversProseExample() {
        expect("311280-888Y", null);
    }

    @Test
    void checksCenturySignsSerialAndLeapYear() {
        expect("131052+308T", null);
        expect("131052U308T", null);
        expect("290200A002C", null);
        expect("290200+002C", ErrorKind.DATE);
        expect("131052-001B", ErrorKind.STRUCTURE);
        expect("131052-900T", ErrorKind.STRUCTURE);
        expect("131052-308A", ErrorKind.CHECKSUM);
    }
}
