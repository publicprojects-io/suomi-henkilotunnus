import assert from "node:assert/strict";
import { describe, test } from "node:test";

import { compact, ERROR_MESSAGES, IdentifierError, isValid, SuomiHenkilotunnus, validate } from "../src/index.js";

/** @typedef {import("../src/index.js").ValidationResult} ValidationResult */

/**
 * Every worked example in spec/index.md, with its documented result.
 *
 * @type {ReadonlyArray<readonly [string, ValidationResult]>}
 */
const WORKED = [
    ["131052-308T", { valid: true }],
    ["131052-308U", { valid: false, error: "Checksum" }],
    ["311152-308T", { valid: false, error: "Date" }],
    ["131052-001T", { valid: false, error: "Structure" }],
    ["131052-308", { valid: false, error: "Length" }],
    ["131052x308T", { valid: false, error: "Characters" }],
    ["131052-308t", { valid: false, error: "Characters" }],
    ["311280-888Y", { valid: true }],
    ["131052+308T", { valid: true }],
    ["131052U308T", { valid: true }],
    ["290200A002C", { valid: true }],
    ["290200+002C", { valid: false, error: "Date" }],
    ["131052-001B", { valid: false, error: "Structure" }],
    ["131052-900T", { valid: false, error: "Structure" }],
    ["131052-308A", { valid: false, error: "Checksum" }],
    ["§31052-308T", { valid: false, error: "Characters" }],
];

describe("@publicprojects/suomi-henkilotunnus-with-javascript", () => {
    test("the documented example is valid, and every constructor agrees with validate", () => {
        assert.deepEqual(validate("131052-308T"), { valid: true });
        assert.equal(isValid("131052-308T"), true);
        const id = SuomiHenkilotunnus.parse("131052-308T");
        assert.equal(id.value, compact("131052-308T"));
        assert.equal(id.value, "131052-308T");
        assert.equal(String(id), id.value);
        assert.equal(JSON.parse(JSON.stringify(id)), id.value);
        assert.equal(SuomiHenkilotunnus.tryParse("131052-308T")?.equals(id), true);
        assert.equal(SuomiHenkilotunnus.parse(compact("131052-308T")).equals(id), true);
        assert.equal(id.equals(null), false);
        assert.equal(id.equals(undefined), false);
        assert.equal(id.equals(id.value), false);
        assert.equal(id.equals({}), false);
    });

    for (const [value, expected] of WORKED) {
        test(`worked example ${JSON.stringify(value)}`, () => {
            assert.deepEqual(validate(value), expected);
            assert.equal(isValid(value), expected.valid);
            if (expected.valid) {
                assert.equal(SuomiHenkilotunnus.parse(value).value, compact(value));
            } else {
                assert.throws(() => SuomiHenkilotunnus.parse(value), { name: "IdentifierError", kind: expected.error });
                assert.equal(SuomiHenkilotunnus.tryParse(value), undefined);
            }
        });
    }

    test("compact is idempotent, and validating a value or its compact form agrees", () => {
        for (const [value] of WORKED) {
            const once = compact(value);
            assert.equal(compact(once), once);
            assert.deepEqual(validate(once), validate(value));
        }
    });

    test("validation is total: no string throws", () => {
        const example = [..."131052-308T"];
        for (let i = 0; i < example.length; i++) {
            for (const replacement of ["é", "€", "𝟘", "\u0000", "a", "Z", "-", " "]) {
                const chars = [...example];
                chars[i] = replacement;
                assert.doesNotThrow(() => validate(chars.join("")));
                assert.doesNotThrow(() => compact(chars.join("")));
            }
        }
        for (let i = 0; i + 1 < example.length; i++) {
            for (const replacement of ["é", "ß", "Ñ", "𝟘"]) {
                const chars = [...example];
                chars.splice(i, 2, replacement);
                assert.doesNotThrow(() => validate(chars.join("")));
            }
        }
        for (let n = 0; n < 40; n++) {
            for (const c of ["0", "9", "A", "é", "€", "§"]) {
                assert.doesNotThrow(() => validate(c.repeat(n)));
            }
        }
        // A lone surrogate is a JavaScript string too.
        assert.doesNotThrow(() => validate("\ud800" + "131052-308T"));
    });

    test("errors name the rule and never echo the input", () => {
        assert.deepEqual(validate("§31052-308T"), { valid: false, error: "Characters" });
        assert.throws(() => SuomiHenkilotunnus.parse("§31052-308T"), IdentifierError);
        try {
            SuomiHenkilotunnus.parse("§31052-308T");
            assert.fail("expected an IdentifierError");
        } catch (error) {
            assert.ok(error instanceof IdentifierError);
            assert.equal(error.kind, "Characters");
            assert.equal(error.message, ERROR_MESSAGES.Characters);
            assert.equal(error.message.includes("§"), false);
        }
        assert.equal(SuomiHenkilotunnus.tryParse("§31052-308T"), undefined);
        assert.equal(ERROR_MESSAGES.Checksum, "the check digit or check letter does not match");
        assert.equal(Object.isFrozen(ERROR_MESSAGES), true);
    });

    test("a value that is not a string is a programming error", () => {
        // @ts-expect-error: a number is not a string.
        assert.throws(() => validate(42), { name: "TypeError", message: /^validate:/ });
        // @ts-expect-error: a number is not a string.
        assert.throws(() => isValid(42), { name: "TypeError", message: /^isValid:/ });
        // @ts-expect-error: null is not a string.
        assert.throws(() => compact(null), { name: "TypeError", message: /^compact:/ });
        // @ts-expect-error: undefined is not a string.
        assert.throws(() => SuomiHenkilotunnus.parse(undefined), { name: "TypeError", message: /^SuomiHenkilotunnus\.parse:/ });
        // @ts-expect-error: undefined is not a string.
        assert.throws(() => SuomiHenkilotunnus.tryParse(undefined), { name: "TypeError", message: /^SuomiHenkilotunnus\.tryParse:/ });
    });

    test("the constructor is private", () => {
        // @ts-expect-error: the constructor is private.
        assert.throws(() => new SuomiHenkilotunnus(Symbol("SuomiHenkilotunnus"), "131052-308T"), TypeError);
    });
});

describe("@publicprojects/suomi-henkilotunnus-with-javascript: scheme-specific cases", () => {
    test("covers prose example", () => {
        assert.deepEqual(validate("311280-888Y"), { valid: true });
    });

    test("checks century signs serial and leap year", () => {
        assert.deepEqual(validate("131052+308T"), { valid: true });
        assert.deepEqual(validate("131052U308T"), { valid: true });
        assert.deepEqual(validate("290200A002C"), { valid: true });
        assert.deepEqual(validate("290200+002C"), { valid: false, error: "Date" });
        assert.deepEqual(validate("131052-001B"), { valid: false, error: "Structure" });
        assert.deepEqual(validate("131052-900T"), { valid: false, error: "Structure" });
        assert.deepEqual(validate("131052-308A"), { valid: false, error: "Checksum" });
    });
});
