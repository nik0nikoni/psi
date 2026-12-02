# Implementation Plan: Desktop Currency Converter

**Branch**: `lab3-specs` (implementation: `lab3-implementation`) | **Date**: 2026-12-02 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/001-currency-converter/spec.md`

## Summary

A WPF desktop application converts an amount between any two currencies quoted by the National
Bank of Moldova (BNM), using the official rates for a chosen date. Rates are fetched as XML over
HTTP, parsed into a rate set quoted against MDL, and every successful set is cached in a local
JSON file. A core `RateService` decides which date to request (weekends map to Friday, empty
answers step back day by day) and falls back to the cache when the source fails. Conversion,
validation and rate selection live in `Core` and are tested offline; the view model drives the
window and is tested without WPF.

## Technical Context

**Language/Version**: C# 14, .NET 10 (`net10.0`; WPF project `net10.0-windows`)

**Primary Dependencies**: WPF (UI); BCL only for HTTP (`HttpClient`), XML (`System.Xml.Linq`) and
JSON (`System.Text.Json`); tests: xUnit, NSubstitute, FlaUI (UIA3)

**Storage**: one JSON file `rates-cache.json` in `%LOCALAPPDATA%\CurrencyConverter\` (or the
`--data` folder)

**Testing**: `dotnet test` from `lab3/`; unit, UI (view model) and E2E (FlaUI) test projects

**Target Platform**: Windows 10/11 desktop

**Project Type**: desktop application

**Performance Goals**: rates shown within 5 s on a normal connection; UI never blocks while
loading

**Constraints**: offline-capable through the cache; HTTP timeout 10 s; at most 10 requests when
stepping back over days without rates (only for dates without rates, so the 5 s goal of SC-004
applies to the usual single request); `decimal` for money

**Scale/Scope**: one window, ~40 currencies, one cached rate set

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Status |
|---|---|---|
| I. Specification before code | `spec.md`, this plan and `tasks.md` are committed on `lab3-specs` before any code on `lab3-implementation` | Pass |
| II. Layered architecture, SOLID | `Wpf → Presentation → Core ← Infrastructure`; Core has no references to WPF, HTTP, IO or serializers; manual composition root in `App.xaml.cs` | Pass |
| III. Side effects behind interfaces | `IRateSource`, `IRateCache`, `IClock`, `IUserDialogs`; infrastructure errors mapped to `RateSourceUnavailableException`, `MalformedRatesException`, `RateCacheException` | Pass |
| IV. Never crash, always explain | `RateService` returns a result object instead of throwing for every expected failure; the view model shows notices and errors | Pass |
| V. Exact money arithmetic | `Currency.RateInMdl` and amounts are `decimal`; rounding only in formatting | Pass |
| VI. Tested by one command | three test projects in `CurrencyConverter.sln`; network replaced by a fake `HttpMessageHandler` (unit) and a local `HttpListener` (E2E) | Pass |

Post-design re-check: the design below introduces no violations; the XML parser is placed in
`Infrastructure` (not `Core`) to keep Core free of serialization APIs.

## Project Structure

### Documentation (this feature)

```text
specs/001-currency-converter/
├── spec.md
├── plan.md              # this file
├── research.md          # Phase 0: decisions and observed BNM behaviour
├── data-model.md        # Phase 1: entities, validation, result states
├── quickstart.md        # Phase 1: how to build, run and validate
├── contracts/
│   ├── bnm-xml-source.md    # external source contract
│   ├── rate-cache.md        # cache file format
│   └── ui-and-cli.md        # window elements, messages, command-line arguments
├── checklists/requirements.md
└── tasks.md             # Phase 2 (/speckit-tasks)
```

### Source Code (`lab3/`)

```text
src/
├── CurrencyConverter.Core/                 # net10.0
│   ├── Models/          Currency, RateSet, ConversionResult, AmountValidationResult, RateLoadResult
│   ├── Abstractions/    IRateSource, IRateCache, IClock, IRateService
│   ├── Exceptions/      RateSourceException (+Unavailable, Malformed), RateCacheException
│   ├── Conversion/      ConversionCalculator
│   ├── Validation/      AmountValidator
│   └── Services/        RateService
├── CurrencyConverter.Infrastructure/       # net10.0
│   ├── Bnm/             BnmXmlParser, BnmRateSource
│   ├── Caching/         JsonRateCache
│   ├── Time/            SystemClock
│   └── Configuration/   AppOptions (--source-url, --data)
├── CurrencyConverter.Presentation/         # net10.0, no WPF
│   ├── Abstractions/    IUserDialogs
│   ├── Mvvm/            ObservableObject, RelayCommand, AsyncRelayCommand
│   └── ViewModels/      MainViewModel, CurrencyOption, Texts (Russian messages)
└── CurrencyConverter.Wpf/                  # net10.0-windows
    ├── App.xaml(.cs)    composition root, no StartupUri
    ├── Views/           MainWindow.xaml(.cs)
    └── Services/        MessageBoxDialogs
tests/
├── CurrencyConverter.UnitTests/            # Core + Infrastructure, offline
├── CurrencyConverter.UiTests/              # MainViewModel against acceptance scenarios
└── CurrencyConverter.E2ETests/             # FlaUI + local HttpListener serving fixture XML
```

**Structure Decision**: the four-project layout of lab 2 is reused because it already satisfies
principle II; test projects mirror the three test levels required by the repository rules.

## Design Overview

1. **Start-up** — `App.OnStartup` parses `AppOptions`, builds `HttpClient` (timeout 10 s),
   `BnmRateSource`, `JsonRateCache`, `SystemClock`, `RateService`, `MessageBoxDialogs`,
   `MainViewModel`, shows `MainWindow` and calls `MainViewModel.LoadRatesAsync()` for today.
2. **Loading** — `RateService.LoadAsync(date)`:
   - Saturday/Sunday are moved to the preceding Friday;
   - up to 10 attempts walking back one day while the source returns "no rates";
   - on success the set is saved to the cache (save failure is reported, not fatal);
   - on `RateSourceException` the cached set (if any) is attached to a `SourceFailed` result.
3. **View model** — applies the result: fills currency lists (keeping the current selection when
   possible), sets the rate info label and notice; for `SourceFailed` with a cache asks
   `IUserDialogs.Confirm` and, on yes, uses the cached set marked as cached.
4. **Convert** — `AmountValidator` → `ConversionCalculator` → formatted result and unit rates.
   Invalid amounts show the error and clear the result.

## Complexity Tracking

No constitution violations.
