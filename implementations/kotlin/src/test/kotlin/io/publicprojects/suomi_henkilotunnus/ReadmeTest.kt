// The README's code examples, run as tests so that the README cannot drift from the code.
// Generated from the same snippets as the README.
package io.publicprojects.suomi_henkilotunnus

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNull
import kotlin.test.assertTrue

class ReadmeTest {
    /** README: 1. Validate what the user typed */
    @Test
    fun tutorial1() {
        val typed = "131052-308T"
        if (SuomiHenkilotunnus.validate(typed) == null) {
            // Accept the value.
        }
        assertTrue(SuomiHenkilotunnus.isValid(typed))
    }

    /** README: 2. Tell the user what is wrong */
    @Test
    fun tutorial2() {
        fun message(error: ErrorKind): String = when (error) {
            ErrorKind.CHARACTERS -> "This number contains characters that are not allowed."
            ErrorKind.LENGTH -> "This number has the wrong number of characters."
            ErrorKind.CHECKSUM -> "This number looks mistyped: its check digit does not match."
            ErrorKind.DATE -> "The date of birth in this number is not a real date."
            ErrorKind.STRUCTURE -> "This number does not follow the issuing rules."
        }

        val error = SuomiHenkilotunnus.validate("\u00a731052-308T")
        assertEquals("This number contains characters that are not allowed.", error?.let { message(it) })
    }

    /** README: 3. Keep the validated value */
    @Test
    fun tutorial3() {
        val id = SuomiHenkilotunnus.parse("131052-308T")
        assertEquals("131052-308T", id.value)
        assertEquals("stored 11 characters", "stored ${id.value.length} characters")
    }

    /** README: 4. Normalize before storing */
    @Test
    fun tutorial4() {
        assertEquals("131052-308T", SuomiHenkilotunnus.compact("131052-308T"))
    }

    /** README: 5. Check many values at once */
    @Test
    fun tutorial5() {
        val inputs = listOf("131052-308T", "\u00a731052-308T", "")
        val accepted = inputs.filter { SuomiHenkilotunnus.isValid(it) }
        assertEquals(listOf("131052-308T"), accepted)

        val problems = inputs.mapNotNull { SuomiHenkilotunnus.validate(it) }
        assertEquals(2, problems.size)
    }

    /** README: 6. Catch an invalid value */
    @Test
    fun tutorial6() {
        val thrown = assertFailsWith<IdentifierException> { SuomiHenkilotunnus.parse("\u00a731052-308T") }
        assertEquals(ErrorKind.CHARACTERS, thrown.kind)
        assertNull(SuomiHenkilotunnus.parseOrNull("\u00a731052-308T"))
    }
}
