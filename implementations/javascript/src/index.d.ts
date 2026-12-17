/**
 * # Personal Identity Code (HETU) — Finland
 *
 * Validate the Personal Identity Code (HETU) of Finland (Henkilötunnus (HETU)).
 *
 * Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+
 * for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males and
 * even for females; for people born in Finland the range is 002–899), and Q is the check character
 * (a digit or letter from a defined alphabet). Example: 311280-888Y.
 *
 * **Where to find it:** Finnish ID card, passport, residence permit, driving licence, and the
 * Suomi.fi portal.
 *
 * | | |
 * |---|---|
 * | Country | Finland (Suomi), ISO 3166 code `FI` |
 * | Identifier | Personal Identity Code (HETU) |
 * | Native name | Henkilötunnus (HETU) |
 * | Check digit | yes, verified by this package |
 *
 * ## Format
 *
 * 11 characters in the format DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+,
 * -, or A), ZZZ is an individual number (odd male, even female), Q is the checksum.
 *
 * ## Validation rules
 *
 * DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
 * three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
 * number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing
 * is re-cased.
 *
 * The rules are tried in order and the first one broken is reported:
 *
 * - `"Characters"`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
 * - `"Length"`: too few or too many characters once separators are removed.
 * - `"Date"`: the embedded date of birth is not a real calendar date.
 * - `"Structure"`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block, a region code that does not exist, or a serial that is never issued.
 * - `"Checksum"`: the check digit or check letter does not match the rest of the number, which usually means a typing mistake.
 *
 * Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
 * that passes is well formed; it does not prove that the identifier was issued.
 *
 * ## Example
 *
 * ```js
 * import { validate, SuomiHenkilotunnus } from "@publicprojects/suomi-henkilotunnus-with-javascript";
 *
 * validate("131052-308T"); // { valid: true }
 * SuomiHenkilotunnus.parse("131052-308T").value; // "131052-308T"
 * ```
 *
 * This package is the JavaScript twin of the Rust crate `suomi-henkilotunnus`: same rules, same
 * error
 * kinds, same worked examples. The contract is in `spec/index.md`.
 *
 * @packageDocumentation
 */

/**
 * The rule an identifier broke. The kinds are the same in every identifier package of this
 * family, and match the Rust crates' `Error` variants.
 */
export type ErrorKind = "Characters" | "Length" | "Checksum" | "Date" | "Structure";

/** The result of {@link validate}: valid, or invalid with the first rule broken. */
export type ValidationResult =
    | { readonly valid: true }
    | { readonly valid: false; readonly error: ErrorKind };

/**
 * A short lower-case description of each {@link ErrorKind}, the same text as the Rust crate's
 * `Display`. It never contains any part of the input.
 */
export declare const ERROR_MESSAGES: {
    readonly Characters: "characters that cannot appear in this identifier";
    readonly Length: "the wrong number of characters";
    readonly Checksum: "the check digit or check letter does not match";
    readonly Date: "an embedded date that is not a real calendar date";
    readonly Structure: "a structural rule of the scheme is broken";
};

/**
 * Thrown by {@link SuomiHenkilotunnus.parse} for a value that {@link validate} rejects. Its `kind` names
 * the rule broken and its `message` is {@link ERROR_MESSAGES}`[kind]`; neither contains any
 * part of the input, so it is safe to log.
 */
export declare class IdentifierError extends Error {
    /** The rule the value broke. */
    readonly kind: ErrorKind;
    /** @param kind - The rule the value broke. */
    constructor(kind: ErrorKind);
}

/**
 * Validates a Personal Identity Code (HETU) (Finland): `{ valid: true }`, or
 * `{ valid: false, error }` naming the first rule broken.
 *
 * @param value - The identifier as typed or stored, with or without separators.
 * @throws TypeError when `value` is not a string.
 *
 * @example
 * ```ts
 * validate("131052-308T"); // { valid: true }
 * validate("§31052-308T"); // { valid: false, error: "Characters" }
 * ```
 */
export declare function validate(value: string): ValidationResult;

/**
 * True when {@link validate} accepts the identifier.
 *
 * @param value - The identifier as typed or stored.
 * @throws TypeError when `value` is not a string.
 */
export declare function isValid(value: string): boolean;

/**
 * The identifier as the validator reads it: separators removed (removes spaces only, because "-" is
 * a century sign); nothing else is touched.
 *
 * @param value - The identifier as typed or stored.
 * @throws TypeError when `value` is not a string.
 *
 * @example
 * ```ts
 * compact("131052-308T"); // "131052-308T"
 * ```
 */
export declare function compact(value: string): string;

/**
 * A Personal Identity Code (HETU) (Finland) that has passed {@link validate}, held in its
 * {@link compact} form. Make one with {@link SuomiHenkilotunnus.parse} or {@link SuomiHenkilotunnus.tryParse}.
 */
export declare class SuomiHenkilotunnus {
    #private;
    private constructor();
    /**
     * Validates the identifier and keeps its {@link compact} form.
     *
     * @throws {@link IdentifierError} naming the first rule broken.
     * @throws TypeError when `value` is not a string.
     */
    static parse(value: string): SuomiHenkilotunnus;
    /**
     * Like {@link SuomiHenkilotunnus.parse}, but returns `undefined` instead of throwing for an
     * invalid value.
     *
     * @throws TypeError when `value` is not a string.
     */
    static tryParse(value: string): SuomiHenkilotunnus | undefined;
    /** The identifier in its {@link compact} form. */
    get value(): string;
    /** True when both hold the same identifier (compared in {@link compact} form). */
    equals(other: unknown): boolean;
    /** The {@link compact} form, without separators. */
    toString(): string;
    /** The {@link compact} form, so `JSON.stringify` writes the identifier as a string. */
    toJSON(): string;
}
