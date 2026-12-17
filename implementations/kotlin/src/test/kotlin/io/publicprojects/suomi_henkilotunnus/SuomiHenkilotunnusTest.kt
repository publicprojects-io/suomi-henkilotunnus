package io.publicprojects.suomi_henkilotunnus

import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus.Companion.compact
import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus.Companion.isValid
import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus.Companion.parse
import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus.Companion.parseOrNull
import io.publicprojects.suomi_henkilotunnus.SuomiHenkilotunnus.Companion.validate
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class SuomiHenkilotunnusTest {
    /** Every worked example in spec/index.md, with its documented result (null when valid). */
    private val worked: List<Pair<String, ErrorKind?>> = listOf(
            "131052-308T" to null,
            "131052-308U" to ErrorKind.CHECKSUM,
            "311152-308T" to ErrorKind.DATE,
            "131052-001T" to ErrorKind.STRUCTURE,
            "131052-308" to ErrorKind.LENGTH,
            "131052x308T" to ErrorKind.CHARACTERS,
            "131052-308t" to ErrorKind.CHARACTERS,
            "311280-888Y" to null,
            "131052+308T" to null,
            "131052U308T" to null,
            "290200A002C" to null,
            "290200+002C" to ErrorKind.DATE,
            "131052-001B" to ErrorKind.STRUCTURE,
            "131052-900T" to ErrorKind.STRUCTURE,
            "131052-308A" to ErrorKind.CHECKSUM,
            "\u00a731052-308T" to ErrorKind.CHARACTERS,
    )

    /** Asserts the result of validate for one value; a null expected kind means valid. */
    private fun expect(value: String, expected: ErrorKind?) {
        assertEquals(expected, validate(value), value)
    }

    @Test
    fun exampleIsValidAndEveryConstructorAgrees() {
        expect("131052-308T", null)
        assertTrue(isValid("131052-308T"))
        val id = parse("131052-308T")
        assertEquals(compact("131052-308T"), id.value)
        assertEquals("131052-308T", id.value)
        assertEquals(id.value, id.toString())
        assertEquals(id, parseOrNull("131052-308T"))
        assertEquals(id.hashCode(), assertNotNull(parseOrNull("131052-308T")).hashCode())
        assertEquals(0, id.compareTo(parse("131052-308T")))
    }

    @Test
    fun workedExamples() {
        for ((value, expected) in worked) {
            expect(value, expected)
            assertEquals(expected == null, isValid(value), value)
            if (expected == null) {
                assertEquals(compact(value), parse(value).value, value)
            } else {
                val thrown = assertFailsWith<IdentifierException>(value) { parse(value) }
                assertEquals(expected, thrown.kind, value)
                assertNull(parseOrNull(value), value)
            }
        }
    }

    @Test
    fun compactIsIdempotent() {
        for ((value, expected) in worked) {
            val once = compact(value)
            assertEquals(once, compact(once), value)
            expect(once, expected)
        }
    }

    @Test
    fun validationIsTotal() {
        val chars = "131052-308T".codePoints().toArray().map { String(Character.toChars(it)) }
        for (i in chars.indices) {
            for (replacement in listOf("\u00e9", "\u20ac", "\ud835\udfd8", "\u0000", "a", "Z", "-", " ")) {
                val value = chars.toMutableList().also { it[i] = replacement }.joinToString("")
                validate(value)
                compact(value)
            }
        }
        for (i in 0 until chars.size - 1) {
            for (replacement in listOf("\u00e9", "\u00df", "\u00d1", "\ud835\udfd8")) {
                val value = chars.subList(0, i).joinToString("") + replacement +
                    chars.subList(i + 2, chars.size).joinToString("")
                validate(value)
            }
        }
        for (n in 0 until 40) {
            for (c in listOf("0", "9", "A", "\u00e9", "\u20ac", "\u00a7")) {
                validate(c.repeat(n))
            }
        }
    }

    @Test
    fun errorsNameTheRuleAndNeverEchoTheInput() {
        expect("\u00a731052-308T", ErrorKind.CHARACTERS)
        val thrown = assertFailsWith<IdentifierException> { parse("\u00a731052-308T") }
        assertEquals(ErrorKind.CHARACTERS, thrown.kind)
        assertEquals(ErrorKind.CHARACTERS.description, thrown.message)
        assertFalse(assertNotNull(thrown.message).contains("\u00a7"))
        assertEquals("the check digit or check letter does not match", ErrorKind.CHECKSUM.description)
        assertEquals(
            listOf(ErrorKind.CHARACTERS, ErrorKind.LENGTH, ErrorKind.CHECKSUM, ErrorKind.DATE, ErrorKind.STRUCTURE),
            ErrorKind.entries.toList(),
        )
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    @Test
    fun coversProseExample() {
        expect("311280-888Y", null)
    }

    @Test
    fun checksCenturySignsSerialAndLeapYear() {
        expect("131052+308T", null)
        expect("131052U308T", null)
        expect("290200A002C", null)
        expect("290200+002C", ErrorKind.DATE)
        expect("131052-001B", ErrorKind.STRUCTURE)
        expect("131052-900T", ErrorKind.STRUCTURE)
        expect("131052-308A", ErrorKind.CHECKSUM)
    }
}
