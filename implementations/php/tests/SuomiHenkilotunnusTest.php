<?php

declare(strict_types=1);

namespace PublicProjects\SuomiHenkilotunnus\Tests;

use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;
use PublicProjects\SuomiHenkilotunnus\ErrorKind;
use PublicProjects\SuomiHenkilotunnus\IdentifierException;
use PublicProjects\SuomiHenkilotunnus\SuomiHenkilotunnus;

final class SuomiHenkilotunnusTest extends TestCase
{
    /**
     * Every worked example in spec/index.md, with its documented result (null when valid).
     *
     * @return list<array{string, ?ErrorKind}>
     */
    public static function worked(): array
    {
        return [
            ['131052-308T', null],
            ['131052-308U', ErrorKind::Checksum],
            ['311152-308T', ErrorKind::Date],
            ['131052-001T', ErrorKind::Structure],
            ['131052-308', ErrorKind::Length],
            ['131052x308T', ErrorKind::Characters],
            ['131052-308t', ErrorKind::Characters],
            ['311280-888Y', null],
            ['131052+308T', null],
            ['131052U308T', null],
            ['290200A002C', null],
            ['290200+002C', ErrorKind::Date],
            ['131052-001B', ErrorKind::Structure],
            ['131052-900T', ErrorKind::Structure],
            ['131052-308A', ErrorKind::Checksum],
            ['§31052-308T', ErrorKind::Characters],
        ];
    }

    /**
     * Asserts the result of validate for one value; a null expected kind means valid.
     */
    private function expect(string $value, ?ErrorKind $expected): void
    {
        self::assertSame($expected, SuomiHenkilotunnus::validate($value), $value);
    }

    public function testExampleIsValidAndEveryConstructorAgrees(): void
    {
        $this->expect('131052-308T', null);
        self::assertTrue(SuomiHenkilotunnus::isValid('131052-308T'));
        $id = SuomiHenkilotunnus::parse('131052-308T');
        self::assertSame(SuomiHenkilotunnus::compact('131052-308T'), $id->value());
        self::assertSame('131052-308T', $id->value());
        self::assertSame($id->value(), (string) $id);
        $again = SuomiHenkilotunnus::tryParse('131052-308T');
        self::assertNotNull($again);
        self::assertTrue($id->equals($again));
        self::assertTrue($id->equals(SuomiHenkilotunnus::parse(SuomiHenkilotunnus::compact('131052-308T'))));
        self::assertFalse($id->equals($id->value()));
        self::assertSame('"131052-308T"', json_encode($id, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
    }

    #[DataProvider('worked')]
    public function testWorkedExamples(string $value, ?ErrorKind $expected): void
    {
        $this->expect($value, $expected);
        self::assertSame($expected === null, SuomiHenkilotunnus::isValid($value));
        if ($expected === null) {
            self::assertSame(SuomiHenkilotunnus::compact($value), SuomiHenkilotunnus::parse($value)->value());
        } else {
            try {
                SuomiHenkilotunnus::parse($value);
                self::fail('parse accepted an invalid value');
            } catch (IdentifierException $e) {
                self::assertSame($expected, $e->kind());
            }
            self::assertNull(SuomiHenkilotunnus::tryParse($value));
        }
    }

    #[DataProvider('worked')]
    public function testCompactIsIdempotent(string $value, ?ErrorKind $expected): void
    {
        $once = SuomiHenkilotunnus::compact($value);
        self::assertSame($once, SuomiHenkilotunnus::compact($once));
        $this->expect($once, $expected);
    }

    public function testValidationIsTotal(): void
    {
        $chars = preg_split('//u', '131052-308T', -1, PREG_SPLIT_NO_EMPTY);
        self::assertIsArray($chars);
        $n = count($chars);
        $values = [];
        for ($i = 0; $i < $n; $i++) {
            foreach (['é', '€', '𝟘', "\0", 'a', 'Z', '-', ' '] as $replacement) {
                $copy = $chars;
                $copy[$i] = $replacement;
                $values[] = implode('', $copy);
            }
        }
        for ($i = 0; $i + 1 < $n; $i++) {
            foreach (['é', 'ß', 'Ñ', '𝟘'] as $replacement) {
                $values[] = implode('', array_slice($chars, 0, $i)) . $replacement . implode('', array_slice($chars, $i + 2));
            }
        }
        for ($k = 0; $k < 40; $k++) {
            foreach (['0', '9', 'A', 'é', '€', '§'] as $c) {
                $values[] = str_repeat($c, $k);
            }
        }
        // Invalid UTF-8 is a PHP string too.
        $values[] = "\xff\xfe";
        foreach ($values as $value) {
            $result = SuomiHenkilotunnus::validate($value);
            self::assertSame($result === null, SuomiHenkilotunnus::isValid($value));
            $once = SuomiHenkilotunnus::compact($value);
            self::assertSame($once, SuomiHenkilotunnus::compact($once));
            self::assertSame($result, SuomiHenkilotunnus::validate($once));
        }
    }

    public function testErrorsNameTheRuleAndNeverEchoTheInput(): void
    {
        $this->expect('§31052-308T', ErrorKind::Characters);
        try {
            SuomiHenkilotunnus::parse('§31052-308T');
            self::fail('parse accepted an invalid value');
        } catch (IdentifierException $e) {
            self::assertSame(ErrorKind::Characters, $e->kind());
            self::assertSame(ErrorKind::Characters->description(), $e->getMessage());
            self::assertStringNotContainsString('§', $e->getMessage());
        }
        self::assertSame('the check digit or check letter does not match', ErrorKind::Checksum->description());
        self::assertSame(
            [ErrorKind::Characters, ErrorKind::Length, ErrorKind::Checksum, ErrorKind::Date, ErrorKind::Structure],
            ErrorKind::cases(),
        );
        foreach (ErrorKind::cases() as $kind) {
            self::assertSame($kind->name, $kind->value);
        }
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    public function testCoversProseExample(): void
    {
        $this->expect('311280-888Y', null);
    }

    public function testChecksCenturySignsSerialAndLeapYear(): void
    {
        $this->expect('131052+308T', null);
        $this->expect('131052U308T', null);
        $this->expect('290200A002C', null);
        $this->expect('290200+002C', ErrorKind::Date);
        $this->expect('131052-001B', ErrorKind::Structure);
        $this->expect('131052-900T', ErrorKind::Structure);
        $this->expect('131052-308A', ErrorKind::Checksum);
    }
}
