// The README's code examples, run as tests so that the README cannot drift from the code.
// Generated from the same snippets as the README.
package io.publicprojects.suomi_henkilotunnus;

import static org.junit.jupiter.api.Assertions.*;

import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.Test;

class SuomiHenkilotunnusReadmeTest {
    /** README: 1. Validate what the user typed */
    @Test
    void tutorial1() {
        String typed = "131052-308T";
        if (SuomiHenkilotunnus.validate(typed).isEmpty()) {
            // Accept the value.
        }
        assertTrue(SuomiHenkilotunnus.isValid(typed));
    }

    /** README: 2. Tell the user what is wrong */
    @Test
    void tutorial2() {
        java.util.function.Function<ErrorKind, String> message = error -> switch (error) {
                case CHARACTERS -> "This number contains characters that are not allowed.";
                case LENGTH -> "This number has the wrong number of characters.";
                case CHECKSUM -> "This number looks mistyped: its check digit does not match.";
                case DATE -> "The date of birth in this number is not a real date.";
                case STRUCTURE -> "This number does not follow the issuing rules.";
        };

        Optional<ErrorKind> error = SuomiHenkilotunnus.validate("\u00a731052-308T");
        assertEquals("This number contains characters that are not allowed.", error.map(message).orElse(""));
    }

    /** README: 3. Keep the validated value */
    @Test
    void tutorial3() {
        SuomiHenkilotunnus id = SuomiHenkilotunnus.parse("131052-308T");
        assertEquals("131052-308T", id.value());
        assertEquals("stored 11 characters", "stored " + id.value().length() + " characters");
    }

    /** README: 4. Normalize before storing */
    @Test
    void tutorial4() {
        assertEquals("131052-308T", SuomiHenkilotunnus.compact("131052-308T"));
    }

    /** README: 5. Check many values at once */
    @Test
    void tutorial5() {
        List<String> inputs = List.of("131052-308T", "\u00a731052-308T", "");
        List<String> accepted = inputs.stream().filter(SuomiHenkilotunnus::isValid).toList();
        assertEquals(List.of("131052-308T"), accepted);

        long problems = inputs.stream().map(SuomiHenkilotunnus::validate).filter(Optional::isPresent).count();
        assertEquals(2, problems);
    }

    /** README: 6. Catch an invalid value */
    @Test
    void tutorial6() {
        IdentifierException thrown = assertThrows(IdentifierException.class, () -> SuomiHenkilotunnus.parse("\u00a731052-308T"));
        assertEquals(ErrorKind.CHARACTERS, thrown.kind());
        assertTrue(SuomiHenkilotunnus.tryParse("\u00a731052-308T").isEmpty());
    }
}
