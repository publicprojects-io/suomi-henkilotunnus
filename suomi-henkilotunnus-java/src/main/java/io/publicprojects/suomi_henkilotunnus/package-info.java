/**
 * Validate the Personal Identity Code (HETU) of Finland (Henkilötunnus (HETU)).
 *
 * <p>Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+
 * for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males and
 * even for females; for people born in Finland the range is 002–899), and Q is the check character
 * (a digit or letter from a defined alphabet). Example: 311280-888Y.
 *
 * <p>DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
 * three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
 * number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing
 * is re-cased.
 *
 * <p>The rules are tried in order and the first one broken is reported:
 *
 * <ul>
 *   <li>{@link ErrorKind#CHARACTERS}: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.</li>
 *   <li>{@link ErrorKind#LENGTH}: too few or too many characters once separators are removed.</li>
 *   <li>{@link ErrorKind#DATE}: the embedded date of birth is not a real calendar date.</li>
 *   <li>{@link ErrorKind#STRUCTURE}: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.</li>
 *   <li>{@link ErrorKind#CHECKSUM}: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.</li>
 * </ul>
 *
 * <p>Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A
 * value that passes is well formed; it does not prove that the identifier was issued.
 *
 * <p>This package is the Java twin of the Rust crate {@code suomi-henkilotunnus}: same rules, same error
 * kinds, same worked examples. The contract is in {@code spec/index.md}.
 */
package io.publicprojects.suomi_henkilotunnus;
