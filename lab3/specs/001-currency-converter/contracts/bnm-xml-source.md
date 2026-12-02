# Contract: BNM XML rate source

**Request**: `GET {baseUrl}/en/official_exchange_rates?get_xml=1&date={dd.MM.yyyy}`

- `baseUrl` defaults to `https://www.bnm.md`; overridden with `--source-url`.
- Timeout 10 s.

**Response handling** (`BnmRateSource.GetRatesAsync`):

| Answer | Result |
|---|---|
| 200 + valid `ValCurs` with ≥ 1 valid `Valute` | `RateSet` (`RateDate` = `ValCurs/@Date`, MDL added, sorted by code) |
| 200 + `ValCurs` with no `Valute`, or empty body | `null` (no rates for this date) |
| 404 | `null` |
| other non-success status | `RateSourceUnavailableException` |
| network error / timeout | `RateSourceUnavailableException` |
| not XML, root is not `ValCurs`, missing/invalid `Date`, a `Valute` with missing `CharCode`, `Nominal` ≤ 0 or non-integer, `Value` ≤ 0 or not a number | `MalformedRatesException` |

**Parsing rules** (`BnmXmlParser.Parse(string xml)`):

- `Date` format `dd.MM.yyyy`; numbers parsed with invariant culture (`20.1312`).
- `CharCode` trimmed and upper-cased; duplicates: first wins.
- `Name` falls back to `CharCode` when empty.
- Fields `ID` and `NumCode` are ignored.
