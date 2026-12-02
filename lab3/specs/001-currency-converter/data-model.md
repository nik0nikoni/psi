# Data Model: Desktop Currency Converter

All monetary values are `decimal`. Types live in `CurrencyConverter.Core` unless stated.

## Currency

| Field | Type | Rules |
|---|---|---|
| `Code` | string | 3 upper-case letters, unique within a rate set |
| `Name` | string | non-empty; `MDL` → "Moldovan Leu" |
| `Nominal` | int | > 0 (1, 10 or 100 in practice) |
| `RateInMdl` | decimal | > 0, MDL for `Nominal` units |
| `UnitRate` | decimal (computed) | `RateInMdl / Nominal` |

`Currency.Mdl` is the base currency: `("MDL", "Moldovan Leu", 1, 1m)`.

## RateSet

| Field | Type | Rules |
|---|---|---|
| `RateDate` | DateOnly | date the rates belong to (from the source answer) |
| `SourceName` | string | "National Bank of Moldova (bnm.md)" |
| `Currencies` | IReadOnlyList<Currency> | at least one currency; MDL is added if absent; sorted by code |
| `RetrievedAt` | DateTimeOffset | moment of the successful request |
| `IsFromCache` | bool | true only for a set returned from the cache; not persisted |

Method: `Currency? Find(string code)`.

## AmountValidationResult (from `AmountValidator.Validate(string? input)`)

| Field | Type |
|---|---|
| `IsValid` | bool |
| `Amount` | decimal (valid only) |
| `Error` | `AmountError`: `None`, `Empty`, `NotANumber`, `NotPositive`, `TooLarge`, `TooManyDecimals` |

Rules (in order): trim; empty → `Empty`; contains anything except digits and at most one `,`/`.`
(optional leading `-`) → `NotANumber`; value ≤ 0 → `NotPositive`; more than 15 integer digits →
`TooLarge`; more than 4 fractional digits → `TooManyDecimals`.

## ConversionResult (from `ConversionCalculator.Convert(amount, from, to)`)

| Field | Type |
|---|---|
| `Amount` | decimal |
| `From`, `To` | Currency |
| `ConvertedAmount` | decimal, `Amount × From.UnitRate / To.UnitRate` (exactly `Amount` when codes equal) |
| `DirectRate` | decimal, 1 `From` in `To` |
| `ReverseRate` | decimal, 1 `To` in `From` |

`amount ≤ 0` → `ArgumentOutOfRangeException` (callers validate first).

## RateLoadResult (from `IRateService.LoadAsync(DateOnly requestedDate)`)

| Field | Type | Meaning |
|---|---|---|
| `Status` | `RateLoadStatus`: `Loaded`, `NotFound`, `SourceFailed` | outcome |
| `RequestedDate` | DateOnly | date asked by the user |
| `Rates` | RateSet? | set to use (`Loaded`) |
| `CachedRates` | RateSet? | cached set offered after `SourceFailed` (may be null) |
| `ErrorMessage` | string? | reason for `SourceFailed` / `NotFound` |
| `CacheSaveFailed` | bool | `Loaded`, but saving the cache failed |
| `IsDifferentDate` | bool (computed) | `Rates.RateDate != RequestedDate` |

### State flow

```text
requested date ──weekend?──► Friday
      │
      ▼
 try date d (max 10 times) ── source returns rates ──► save cache ──► Loaded
      │                     └─ "no rates" ──► d = d - 1 ──┘
      │                     └─ RateSourceException ──► SourceFailed (+ CachedRates from cache)
      └─ 10 attempts without rates ──► NotFound
```

## Exceptions

| Exception | Thrown by | Meaning |
|---|---|---|
| `RateSourceUnavailableException : RateSourceException` | `BnmRateSource` | network error, timeout, HTTP error other than 404 |
| `MalformedRatesException : RateSourceException` | `BnmXmlParser` / `BnmRateSource` | invalid XML or values |
| `RateCacheException` | `JsonRateCache.Save` | cache file cannot be written |

## Interfaces

```csharp
public interface IRateSource { Task<RateSet?> GetRatesAsync(DateOnly date, CancellationToken ct); } // null = no rates
public interface IRateCache  { RateSet? Load(); void Save(RateSet rates); }
public interface IClock      { DateOnly Today { get; } DateTimeOffset Now { get; } }
public interface IRateService{ Task<RateLoadResult> LoadAsync(DateOnly requestedDate, CancellationToken ct = default); }
// Presentation
public interface IUserDialogs{ bool Confirm(string message, string title); void ShowError(string message, string title); }
```
