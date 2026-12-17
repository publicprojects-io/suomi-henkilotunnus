import Foundation
import XCTest
import PublicProjectsSuomiHenkilotunnus

final class SuomiHenkilotunnusTests: XCTestCase {
    /// Every worked example in spec/index.md, with its documented result (nil when valid).
    let worked: [(String, ErrorKind?)] = [
        ("131052-308T", nil),
        ("131052-308U", .checksum),
        ("311152-308T", .date),
        ("131052-001T", .structure),
        ("131052-308", .length),
        ("131052x308T", .characters),
        ("131052-308t", .characters),
        ("311280-888Y", nil),
        ("131052+308T", nil),
        ("131052U308T", nil),
        ("290200A002C", nil),
        ("290200+002C", .date),
        ("131052-001B", .structure),
        ("131052-900T", .structure),
        ("131052-308A", .checksum),
        ("§31052-308T", .characters),
    ]

    /// Asserts the result of `validate` for one value; nil means valid.
    func expect(_ value: String, _ want: ErrorKind?, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(SuomiHenkilotunnus.validate(value), want, "validate(\(value.debugDescription))", file: file, line: line)
    }

    /// Asserts that two strings have the same UTF-8 bytes (String == would allow canonical
    /// equivalents).
    func sameBytes(_ a: String, _ b: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(Array(a.utf8), Array(b.utf8), "\(a.debugDescription) != \(b.debugDescription)", file: file, line: line)
    }

    func testExampleIsValidAndEveryConstructorAgrees() throws {
        expect("131052-308T", nil)
        XCTAssertTrue(SuomiHenkilotunnus.isValid("131052-308T"))
        let id = try SuomiHenkilotunnus.parse("131052-308T")
        sameBytes(id.value, SuomiHenkilotunnus.compact("131052-308T"))
        sameBytes(id.value, "131052-308T")
        sameBytes(id.description, id.value)
        XCTAssertEqual(SuomiHenkilotunnus("131052-308T"), id)
        XCTAssertEqual(SuomiHenkilotunnus(id.description), id)
        XCTAssertEqual(try SuomiHenkilotunnus.parse(SuomiHenkilotunnus.compact("131052-308T")), id, "two spellings of one identifier differ")
        XCTAssertEqual(Set([id, try SuomiHenkilotunnus.parse(SuomiHenkilotunnus.compact("131052-308T"))]).count, 1)
        XCTAssertFalse(id < id)
        let data = try JSONEncoder().encode([id])
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        XCTAssertEqual(String(decoding: try encoder.encode([id]), as: UTF8.self), "[\"131052-308T\"]")
        XCTAssertEqual(try JSONDecoder().decode([SuomiHenkilotunnus].self, from: data), [id])
        XCTAssertThrowsError(try JSONDecoder().decode([SuomiHenkilotunnus].self, from: Data("[\"§31052-308T\"]".utf8)))
    }

    func testWorkedExamples() {
        for (value, want) in worked {
            expect(value, want)
            XCTAssertEqual(SuomiHenkilotunnus.isValid(value), want == nil, "isValid(\(value.debugDescription)) disagrees with validate")
            XCTAssertEqual(SuomiHenkilotunnus(value) == nil, want != nil)
            do {
                let id = try SuomiHenkilotunnus.parse(value)
                XCTAssertNil(want, "parse(\(value.debugDescription)) accepted")
                sameBytes(id.value, SuomiHenkilotunnus.compact(value))
            } catch {
                XCTAssertEqual(error as? ErrorKind, want, "parse(\(value.debugDescription)) threw \(error)")
            }
        }
    }

    func testCompactIsIdempotent() {
        for (value, want) in worked {
            let once = SuomiHenkilotunnus.compact(value)
            sameBytes(SuomiHenkilotunnus.compact(once), once)
            expect(once, want)
        }
    }

    func testValidationIsTotal() {
        let scalars = Array("131052-308T".unicodeScalars)
        let replacements: [Unicode.Scalar] = ["é", "€", "𝟘", "\u{0}", "a", "Z", "-", " ", "\u{301}"]
        for i in scalars.indices {
            for r in replacements {
                var copied = scalars
                copied[i] = r
                let value = String(String.UnicodeScalarView(copied))
                _ = SuomiHenkilotunnus.validate(value)
                _ = SuomiHenkilotunnus.compact(value)
                _ = SuomiHenkilotunnus(value)
            }
        }
        for i in 0..<max(scalars.count - 1, 0) {
            for r in ["é", "ß", "Ñ", "𝟘", "e\u{301}", "🇬🇧"] {
                let value = String(String.UnicodeScalarView(scalars[..<i])) + r + String(String.UnicodeScalarView(scalars[(i + 2)...]))
                _ = SuomiHenkilotunnus.validate(value)
            }
        }
        for n in 0..<40 {
            for c in ["0", "9", "A", "é", "€", "§"] {
                _ = SuomiHenkilotunnus.validate(String(repeating: c, count: n))
            }
        }
        // Swift strings are always valid Unicode; decoding invalid UTF-8 gives U+FFFD.
        _ = SuomiHenkilotunnus.validate(String(decoding: [0xFF, 0xFE], as: UTF8.self))
    }

    func testErrorsNameTheRuleAndNeverEchoTheInput() {
        let error = SuomiHenkilotunnus.validate("§31052-308T")
        XCTAssertEqual(error, .characters)
        XCTAssertEqual(error?.description, "characters that cannot appear in this identifier")
        XCTAssertFalse(String(describing: error).contains("§"))
        XCTAssertEqual(ErrorKind.checksum.description, "the check digit or check letter does not match")
        XCTAssertEqual(ErrorKind.allCases.map(\.rawValue), ["Characters", "Length", "Checksum", "Date", "Structure"])
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    func testCoversProseExample() {
        expect("311280-888Y", nil)
    }

    func testChecksCenturySignsSerialAndLeapYear() {
        expect("131052+308T", nil)
        expect("131052U308T", nil)
        expect("290200A002C", nil)
        expect("290200+002C", .date)
        expect("131052-001B", .structure)
        expect("131052-900T", .structure)
        expect("131052-308A", .checksum)
    }
}
