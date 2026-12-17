import { describe, expect, test } from "vitest";

import { compact, ERROR_MESSAGES, IdentifierError, isValid, validate, SuomiHenkilotunnus, type ValidationResult } from "../src/index.js";

/** Every worked example in spec/index.md, with its documented result. */
const WORKED: ReadonlyArray<readonly [string, ValidationResult]> = [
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

describe("@publicprojects/suomi-henkilotunnus-with-typescript", () => {
    test("the documented example is valid, and every constructor agrees with validate", () => {
        expect(validate("131052-308T")).toEqual({ valid: true });
        expect(isValid("131052-308T")).toBe(true);
        const id = SuomiHenkilotunnus.parse("131052-308T");
        expect(id.value).toBe(compact("131052-308T"));
        expect(id.value).toBe("131052-308T");
        expect(String(id)).toBe(id.value);
        expect(JSON.parse(JSON.stringify(id))).toBe(id.value);
        expect(SuomiHenkilotunnus.tryParse("131052-308T")?.equals(id)).toBe(true);
        expect(id.equals(id)).toBe(true);
        expect(id.equals(SuomiHenkilotunnus.parse(compact("131052-308T")))).toBe(true);
        expect(id.equals(null)).toBe(false);
        expect(id.equals(undefined)).toBe(false);
        expect(id.equals(id.value)).toBe(false);
        expect(id.equals({})).toBe(false);
    });

    test.each(WORKED)("worked example %j", (value, expected) => {
        expect(validate(value)).toEqual(expected);
        expect(isValid(value)).toBe(expected.valid);
        if (expected.valid) {
            expect(SuomiHenkilotunnus.parse(value).value).toBe(compact(value));
        } else {
            expect(() => SuomiHenkilotunnus.parse(value)).toThrow(IdentifierError);
            try {
                SuomiHenkilotunnus.parse(value);
            } catch (error) {
                expect((error as IdentifierError).kind).toBe(expected.error);
            }
            expect(SuomiHenkilotunnus.tryParse(value)).toBeUndefined();
        }
    });

    test("compact is idempotent, and validating a value or its compact form agrees", () => {
        for (const [value] of WORKED) {
            const once = compact(value);
            expect(compact(once)).toBe(once);
            expect(validate(once)).toEqual(validate(value));
        }
    });

    test("validation is total: no string throws", () => {
        const example = [..."131052-308T"];
        for (let i = 0; i < example.length; i++) {
            for (const replacement of ["é", "€", "𝟘", "\u0000", "a", "Z", "-", " "]) {
                const chars = [...example];
                chars[i] = replacement;
                expect(() => validate(chars.join(""))).not.toThrow();
                expect(() => compact(chars.join(""))).not.toThrow();
            }
        }
        for (let i = 0; i + 1 < example.length; i++) {
            for (const replacement of ["é", "ß", "Ñ"]) {
                const chars = [...example];
                chars.splice(i, 2, replacement);
                expect(() => validate(chars.join(""))).not.toThrow();
            }
        }
        for (let n = 0; n < 40; n++) {
            for (const c of ["0", "9", "A", "é", "€", "§"]) {
                expect(() => validate(c.repeat(n))).not.toThrow();
            }
        }
        expect(() => validate("\ud800" + "131052-308T")).not.toThrow();
    });

    test("errors name the rule and never echo the input", () => {
        const result = validate("§31052-308T");
        expect(result).toEqual({ valid: false, error: "Characters" });
        expect(() => SuomiHenkilotunnus.parse("§31052-308T")).toThrow(IdentifierError);
        try {
            SuomiHenkilotunnus.parse("§31052-308T");
        } catch (error) {
            expect(error).toBeInstanceOf(IdentifierError);
            expect((error as IdentifierError).kind).toBe("Characters");
            expect((error as IdentifierError).message).toBe(ERROR_MESSAGES.Characters);
            expect((error as IdentifierError).message).not.toContain("§");
        }
        expect(SuomiHenkilotunnus.tryParse("§31052-308T")).toBeUndefined();
        expect(ERROR_MESSAGES.Checksum).toBe("the check digit or check letter does not match");
        expect(Object.isFrozen(ERROR_MESSAGES)).toBe(true);
    });

    test("a value that is not a string is a programming error", () => {
        expect(() => validate(42 as unknown as string)).toThrow(/^validate:/);
        expect(() => isValid(42 as unknown as string)).toThrow(/^isValid:/);
        expect(() => compact(null as unknown as string)).toThrow(/^compact:/);
        expect(() => SuomiHenkilotunnus.parse(undefined as unknown as string)).toThrow(/^SuomiHenkilotunnus\.parse:/);
        expect(() => SuomiHenkilotunnus.tryParse(undefined as unknown as string)).toThrow(/^SuomiHenkilotunnus\.tryParse:/);
    });
});

describe("@publicprojects/suomi-henkilotunnus-with-typescript: scheme-specific cases", () => {
    test("covers prose example", () => {
        expect(validate("311280-888Y")).toEqual({ valid: true });
    });

    test("checks century signs serial and leap year", () => {
        expect(validate("131052+308T")).toEqual({ valid: true });
        expect(validate("131052U308T")).toEqual({ valid: true });
        expect(validate("290200A002C")).toEqual({ valid: true });
        expect(validate("290200+002C")).toEqual({ valid: false, error: "Date" });
        expect(validate("131052-001B")).toEqual({ valid: false, error: "Structure" });
        expect(validate("131052-900T")).toEqual({ valid: false, error: "Structure" });
        expect(validate("131052-308A")).toEqual({ valid: false, error: "Checksum" });
    });
});
