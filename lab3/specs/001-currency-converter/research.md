# Research: Desktop Currency Converter

## 1. Data source

- **Decision**: official XML of the National Bank of Moldova,
  `https://www.bnm.md/en/official_exchange_rates?get_xml=1&date=DD.MM.YYYY`.
- **Rationale**: official rate, free, no API key or registration, no request quota, covers ~40
  currencies; the brief points to it explicitly. A key-less source also keeps secrets out of the
  repository.
- **Alternatives considered**: free commercial APIs (exchangerate.host, Frankfurter, Open
  Exchange Rates) — need keys or use ECB/market rates, not the Moldovan official rate; HTML
  scraping of bnm.md — fragile compared with the XML feed.

## 2. Observed behaviour of the source (checked 2026-12-02)

| Request date | Answer |
|---|---|
| Working day with rates (27.11.2026, 02.12.2026) | HTTP 200, `<ValCurs Date="…">` with 40 `<Valute>` |
| Saturday/Sunday (28.11.2026, 29.11.2026) | HTTP 200 with Friday's values, but `Date` attribute equals the **requested** weekend date |
| Holiday (01.01.2026) | HTTP 200 with the previous values, labelled with the requested date |
| Future / not yet published (03.12.2026, 25.12.2026) | HTTP 404, empty HTML body |

Sample answer:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<ValCurs Date="02.12.2026" name="Official exchange rate">
  <Valute ID="47">
    <NumCode>978</NumCode>
    <CharCode>EUR</CharCode>
    <Nominal>1</Nominal>
    <Name>Euro</Name>
    <Value>20.1312</Value>
  </Valute>
  <Valute ID="64">
    <NumCode>008</NumCode>
    <CharCode>ALL</CharCode>
    <Nominal>10</Nominal>
    <Name>Albanian lek</Name>
    <Value>2.2448</Value>
  </Valute>
</ValCurs>
```

- **Decision**: map Saturday/Sunday to the preceding Friday before requesting, so the displayed
  date is the real publication date; treat 404, an empty body or a `ValCurs` without `Valute` as
  "no rates for this date" and step back one day (max 10 attempts). Holidays that the source
  labels with the requested date cannot be distinguished and are shown as returned.
- **Rationale**: honest rate date for the common weekend case; robust to empty answers required
  by the brief.

## 3. Conversion formula

- **Decision**: all values are MDL per `Nominal` units. Unit rate `u = Value / Nominal`;
  `result = amount × u(from) / u(to)`; MDL has `u = 1`. Same currency short-circuits to `amount`.
- **Rationale**: one formula covers MDL→X, X→MDL and cross rates; reverse direction is the same
  formula with swapped arguments (tested by round-trip).
- **Alternatives**: storing pairwise rates — redundant.

## 4. Numbers and culture

- **Decision**: `decimal` everywhere; XML parsed with `CultureInfo.InvariantCulture`; user input
  accepts `,` or `.` (normalised to `.` and parsed invariantly, no thousands separators);
  display formatted with `ru-RU` (`N2`, or `N4` when |result| < 1).
- **Rationale**: avoids culture-dependent parsing bugs; matches Russian UI.

## 5. Cache

- **Decision**: single JSON file (`System.Text.Json`) with the last successful rate set; written to
  `rates-cache.json.tmp` and moved over the target (`File.Move(overwrite: true)`); unreadable or
  invalid file → treated as no cache.
- **Rationale**: survives restarts, no extra packages, crash during write does not destroy the
  previous cache.
- **Alternatives**: SQLite — unnecessary for one record; caching raw XML — couples cache to source.

## 6. Network failure handling

- **Decision**: `HttpClient.Timeout = 10 s`. `HttpRequestException`, `TaskCanceledException`
  (timeout) and non-404 error status → `RateSourceUnavailableException`; invalid XML/values →
  `MalformedRatesException`. The service returns `SourceFailed` with the cached set; the view model
  asks the user whether to use it.
- **Rationale**: matches "offer to work with the last successful rate showing its date".

## 7. UI technology and testing

- **Decision**: WPF + MVVM (same as lab 2); view model in a `net10.0` project tested with
  NSubstitute; E2E via FlaUI against a local `HttpListener` that serves fixture XML, selected with
  `--source-url`, and a temporary `--data` folder.
- **Rationale**: no dependency on the live service in tests; offline scenario reproduced by
  pointing `--source-url` to a closed port.
