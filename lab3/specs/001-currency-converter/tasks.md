---

description: "Task list for the desktop currency converter"
---

# Tasks: Desktop Currency Converter

**Input**: Design documents from `specs/001-currency-converter/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/](contracts/)

**Tests**: required by constitution principle VI. Because the course requires a separate Git
branch for tests, implementation phases (branch `lab3-implementation`) are followed by a test
phase (branch `lab3-tests`); each implementation phase states how it is checked.

**Organization**: tasks are grouped by user story; paths are relative to `lab3/`.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on unfinished tasks)
- **[Story]**: US1–US4 from spec.md

---

## Phase 1: Setup

**Purpose**: solution and projects

- [X] T001 Create `CurrencyConverter.sln` with projects `src/CurrencyConverter.Core`, `src/CurrencyConverter.Infrastructure`, `src/CurrencyConverter.Presentation` (all `net10.0`, nullable and implicit usings on) and `src/CurrencyConverter.Wpf` (`net10.0-windows`, `UseWPF`); references `Wpf → Presentation, Infrastructure, Core`, `Presentation → Core`, `Infrastructure → Core` (plan.md, Project Structure)
- [X] T002 [P] Add `rates-cache.json` and `*.tmp` to the root `.gitignore`

---

## Phase 2: Foundational (blocking)

**Purpose**: models and abstractions every story uses

- [X] T003 [P] Create `Currency` record with `Code`, `Name`, `Nominal`, `RateInMdl`, computed `UnitRate` and static `Mdl` in `src/CurrencyConverter.Core/Models/Currency.cs` (data-model.md `Currency.Code`, `Currency.Nominal`, `Currency.RateInMdl`)
- [X] T004 [P] Create `RateSet` (`RateDate`, `SourceName`, `Currencies`, `RetrievedAt`, `IsFromCache`, `Find(code)`), and a factory `RateSet.Create(...)` that adds MDL if absent and sorts by code, in `src/CurrencyConverter.Core/Models/RateSet.cs` (data-model.md `RateSet.RateDate`, `RateSet.SourceName`, `RateSet.Currencies`, `RateSet.RetrievedAt`, `RateSet.IsFromCache`)
- [X] T005 [P] Create `IRateSource`, `IRateCache`, `IClock`, `IRateService` in `src/CurrencyConverter.Core/Abstractions/` (data-model.md, Interfaces)
- [X] T006 [P] Create `RateSourceException`, `RateSourceUnavailableException`, `MalformedRatesException`, `RateCacheException` in `src/CurrencyConverter.Core/Exceptions/`
- [X] T007 [P] Create `SystemClock` in `src/CurrencyConverter.Infrastructure/Time/SystemClock.cs`
- [X] T008 [P] Create `ObservableObject`, `RelayCommand`, `AsyncRelayCommand` in `src/CurrencyConverter.Presentation/Mvvm/` and `IUserDialogs` in `src/CurrencyConverter.Presentation/Abstractions/IUserDialogs.cs`

**Checkpoint**: `dotnet build` succeeds.

---

## Phase 3: User Story 1 — Convert an amount at the official rate (P1) 🎯 MVP

**Goal**: convert between any two currencies of a loaded rate set, both directions, with rate date and source.

**Independent check**: run the app online, convert `100 EUR → MDL`, swap, convert again.

- [X] T009 [P] [US1] Implement `ConversionCalculator.Convert(amount, from, to)` returning `ConversionResult` (`ConvertedAmount`, `DirectRate`, `ReverseRate`; same code → amount) in `src/CurrencyConverter.Core/Conversion/` (data-model.md `ConversionResult.ConvertedAmount`, `ConversionResult.DirectRate`, `ConversionResult.ReverseRate`, research.md §3)
- [X] T010 [P] [US1] Implement `BnmXmlParser.Parse(string xml)` returning `RateSet?` (null for no `Valute`, `MalformedRatesException` for invalid data) in `src/CurrencyConverter.Infrastructure/Bnm/BnmXmlParser.cs` (contracts/bnm-xml-source.md)
- [X] T011 [US1] Implement `BnmRateSource : IRateSource` (URL format, 404/empty → null, other errors → `RateSourceUnavailableException`) in `src/CurrencyConverter.Infrastructure/Bnm/BnmRateSource.cs` (contracts/bnm-xml-source.md)
- [X] T012 [US1] Implement `RateService : IRateService` basic path (request date → `Loaded`) and `RateLoadResult`/`RateLoadStatus` in `src/CurrencyConverter.Core/Services/` and `Models/` (data-model.md `RateLoadResult.Status`)
- [X] T013 [P] [US1] Implement `AppOptions.Parse(args)` (`--source-url`, `--data`, defaults `https://www.bnm.md` and `%LOCALAPPDATA%\CurrencyConverter`) in `src/CurrencyConverter.Infrastructure/Configuration/AppOptions.cs` (contracts/ui-and-cli.md, Command line)
- [X] T014 [US1] Implement `CurrencyOption`, `Texts` and `MainViewModel` (currency lists with EUR/MDL defaults, swap, convert, `CanConvert`, result/unit rates/rate info texts, `LoadRatesAsync` run asynchronously with `IsLoading` and `StatusText` «Загрузка курсов…», Convert disabled while loading — FR-015) in `src/CurrencyConverter.Presentation/ViewModels/` (contracts/ui-and-cli.md)
- [X] T015 [US1] Create `MainWindow.xaml` with all elements and AutomationIds from contracts/ui-and-cli.md, `MessageBoxDialogs : IUserDialogs`, and the composition root in `App.xaml.cs` (no `StartupUri`, `HttpClient` timeout 10 s) in `src/CurrencyConverter.Wpf/`

**Checkpoint**: MVP works online.

---

## Phase 4: User Story 4 — Invalid input is rejected (P2)

**Goal**: invalid amounts give a message and no conversion.

**Independent check**: type `-5`, `0`, `abc`, `1,2,3`, empty.

- [X] T016 [P] [US4] Implement `AmountValidator.Validate(string?)` returning `AmountValidationResult` with `AmountError` in `src/CurrencyConverter.Core/Validation/` (data-model.md `AmountValidationResult.IsValid`, `AmountValidationResult.Amount`, `AmountValidationResult.Error`)
- [X] T017 [US4] Use the validator in `MainViewModel.Convert`: show `Texts` message in `AmountError`, clear previous result (spec US4 scenario 3)

---

## Phase 5: User Story 2 — Rates for a chosen date, weekends and holidays (P2)

**Goal**: correct rate date with notices.

**Independent check**: choose last Sunday; notice names Friday.

- [X] T018 [US2] Extend `RateService.LoadAsync`: weekend → Friday, step back while source returns null (max 10 attempts), `NotFound` after that, `IsDifferentDate` (data-model.md, State flow)
- [X] T019 [US2] Add the date picker binding (`SelectedDate`, `MaxDate` = `IClock.Today`), reload on date change and on Refresh, notice «На … не опубликован, показан курс на …» in `MainViewModel` and `MainWindow.xaml`

---

## Phase 6: User Story 3 — Work offline with the cached rate (P3)

**Goal**: cache survives restart; offline offers cached rate.

**Independent check**: quickstart scenarios 6 and 7.

- [X] T020 [P] [US3] Implement `JsonRateCache : IRateCache` (atomic save via `.tmp`, tolerant load, `IsFromCache = true`) in `src/CurrencyConverter.Infrastructure/Caching/JsonRateCache.cs` (contracts/rate-cache.md, data-model.md `RateSet.IsFromCache`)
- [X] T021 [US3] In `RateService`: save every loaded set (save error → `CacheSaveFailed`), on `RateSourceException` return `SourceFailed` with `CachedRates` from the cache
- [X] T022 [US3] In `MainViewModel`: for `SourceFailed` ask `IUserDialogs.Confirm` when a cache exists, use it with « · из кэша» and the cache notice; otherwise show the error in `StatusText`; show cache-save notice; wire `JsonRateCache` in `App.xaml.cs`

**Checkpoint**: all user stories work; commit and open PR `lab3-implementation → main`.

---

## Phase 7: Tests (branch `lab3-tests`)

- [ ] T023 Create `tests/CurrencyConverter.UnitTests` (xUnit, NSubstitute) and add to the solution; copy a real BNM answer to `tests/CurrencyConverter.UnitTests/TestData/bnm-2026-12-02.xml`
- [ ] T024 [P] Unit tests for `BnmXmlParser`: real sample, nominal 10/100, empty `ValCurs`, invalid XML, wrong root, bad date, non-positive value/nominal, duplicate codes
- [ ] T025 [P] Unit tests for `BnmRateSource` with a fake `HttpMessageHandler`: URL format, 200, 404 → null, 500 → unavailable, network exception and timeout → unavailable, malformed body
- [ ] T026 [P] Unit tests for `ConversionCalculator`: MDL↔X both directions, cross rate, nominal, same currency, round trip (SC-002), non-positive amount
- [ ] T027 [P] Unit tests for `AmountValidator`: every `AmountError`, comma/dot, spaces
- [ ] T028 [P] Unit tests for `RateService`: working day, weekend → Friday, step back, `NotFound` after 10, cache save, save failure, `SourceFailed` with/without cache
- [ ] T029 [P] Unit tests for `JsonRateCache` and `AppOptions`: round trip, missing/corrupted file, locked target, temp file cleanup; argument parsing
- [ ] T030 Create `tests/CurrencyConverter.UiTests`: `MainViewModel` against acceptance scenarios of US1–US4 with NSubstitute
- [ ] T031 Create `tests/CurrencyConverter.E2ETests` (`net10.0-windows`, FlaUI.UIA3): local `HttpListener` serving fixture XML; scenarios: convert and swap, invalid input, weekend notice, offline with seeded cache after restart, offline without cache
- [ ] T032 Fix defects found by the tests and record them for `REPORT.md`

---

## Phase 8: Polish (branch `lab3-report`)

- [ ] T033 [P] Write `README.md` (run, test command, file locations, structure)
- [ ] T034 [P] Write `REPORT.md` (source choice, agent and models, first-try successes, agent mistakes and manual fixes, conformance to the spec)
- [ ] T035 Update the repository root `README.md` table with lab 3

---

## Dependencies & Execution Order

- Setup → Foundational → US1 → (US4, US2) → US3 → Tests → Polish.
- US4 and US2 only touch the validator/service and view model and may follow US1 in any order.
- Tests depend on all implementation phases (separate branch by course rules).

## Parallel Opportunities

- Phase 2: T003–T008 are independent files.
- US1: T009, T010, T013 in parallel; T011 after T010; T014 after T009/T012; T015 last.
- Tests: T024–T029 in parallel.

## Implementation Strategy

1. MVP = Phases 1–3 (online conversion).
2. Add input validation and date handling (Phases 4–5), then offline cache (Phase 6).
3. Commit per phase on `lab3-implementation`; open a PR.
4. Tests on `lab3-tests`, report on `lab3-report`, each merged by PR.
