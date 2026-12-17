---
title: "Test vectors: Personal Identity Code (HETU) (Finland)"
identifier: suomi-henkilotunnus
version: 0.1.1
status: accepted
---

# Test vectors: Personal Identity Code (HETU) (Finland)

Every row is a test that an implementation MUST pass ([REQ-30](requirements.md#req-30),
[REQ-31](requirements.md#req-31)). The same vectors are in
[test-vectors.json](../test-vectors.json). Each comes from the reference implementation's
documentation and tests and is checked against it. Inputs are shown in backticks;
"(empty string)" is the empty string, and `\|` stands for a vertical bar.

## Worked examples

`Expected` is `Ok` (valid) or the error kind `validate(input)` reports. `Compact form` is
`compact(input)`.

| ID | Input | Expected | Compact form |
|---|---|---|---|
| <a id="tv-1"></a>TV-1 | `131052-308T` | `Ok` | `131052-308T` |
| <a id="tv-2"></a>TV-2 | `131052-308U` | `Checksum` | `131052-308U` |
| <a id="tv-3"></a>TV-3 | `311152-308T` | `Date` | `311152-308T` |
| <a id="tv-4"></a>TV-4 | `131052-001T` | `Structure` | `131052-001T` |
| <a id="tv-5"></a>TV-5 | `131052-308` | `Length` | `131052-308` |
| <a id="tv-6"></a>TV-6 | `131052x308T` | `Characters` | `131052x308T` |
| <a id="tv-7"></a>TV-7 | `131052-308t` | `Characters` | `131052-308t` |
| <a id="tv-8"></a>TV-8 | `311280-888Y` | `Ok` | `311280-888Y` |
| <a id="tv-9"></a>TV-9 | `131052+308T` | `Ok` | `131052+308T` |
| <a id="tv-10"></a>TV-10 | `131052U308T` | `Ok` | `131052U308T` |
| <a id="tv-11"></a>TV-11 | `290200A002C` | `Ok` | `290200A002C` |
| <a id="tv-12"></a>TV-12 | `290200+002C` | `Date` | `290200+002C` |
| <a id="tv-13"></a>TV-13 | `131052-001B` | `Structure` | `131052-001B` |
| <a id="tv-14"></a>TV-14 | `131052-900T` | `Structure` | `131052-900T` |
| <a id="tv-15"></a>TV-15 | `131052-308A` | `Checksum` | `131052-308A` |
| <a id="tv-16"></a>TV-16 | `§31052-308T` | `Characters` | `§31052-308T` |

## Compact examples

| ID | Input | `compact(input)` |
|---|---|---|
| <a id="cv-1"></a>CV-1 | `131052-308T` | `131052-308T` |
