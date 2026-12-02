# Specification Analysis Report

Output of `/speckit-analyze` on 2026-12-02 (after `/speckit-tasks`), saved for the course history.
The analysis is read-only; remediation is applied separately after approval.

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| E1 | Coverage | HIGH | data-model.md `RateSet`, tasks.md T004 | `RateSet.RateDate`, `RateSet.SourceName`, `RateSet.RetrievedAt`, `RateSet.IsFromCache` have no explicit `Entity.field` citation in an implementing task (only `RateSet.Currencies`) | Cite the fields in T004 (and `IsFromCache` in T020) |
| E2 | Coverage | HIGH | data-model.md `ConversionResult`, `AmountValidationResult`; tasks.md T009, T016 | `ConversionResult.DirectRate`, `ConversionResult.ReverseRate`, `AmountValidationResult.IsValid`, `AmountValidationResult.Amount` are named but not cited | Add citations to T009 and T016 |
| E3 | Coverage | MEDIUM | spec.md FR-015, contracts/ui-and-cli.md `StatusText`; tasks.md T014 | Loading state («Загрузка курсов…», disabled Convert while loading, no UI freeze) is required but no task mentions it | Add `IsLoading`/`StatusText` to T014 |
| E4 | Coverage | MEDIUM | spec.md SC-004 | Up to 10 sequential requests when stepping back may exceed the 5 s goal; no task bounds total time | Accept: stepping back happens only for dates without rates; note in plan constraints |
| F1 | Inconsistency | LOW | spec.md US2 scenario 2 vs FR-010 | Story says "previous working day", requirement says "preceding Friday" | Use "preceding Friday" in the story (holidays are handled by the step-back rule) |
| U1 | Underspecification | LOW | spec.md FR-007, contracts/ui-and-cli.md | Precision of displayed unit rates not stated (contract example uses 4 decimals) | State "unit rates are shown with 4 decimals" in FR-007 |
| D1 | Duplication | LOW | spec.md Edge Cases, contracts/bnm-xml-source.md | Malformed-answer rules are repeated in both | Keep; the contract is the canonical list |

**Coverage Summary Table:**

| Requirement Key | Has Task? | Task IDs | Notes |
|-----------------|-----------|----------|-------|
| FR-001 window elements | Yes | T015, T019 | |
| FR-002 Convert enabled state | Yes | T014 | loading state see E3 |
| FR-003 amount validation | Yes | T016, T017 | |
| FR-004 BNM source | Yes | T010, T011 | |
| FR-005 currency lists | Yes | T004, T014 | |
| FR-006 formula, rounding | Yes | T009, T014 | |
| FR-007 unit rates | Yes | T009, T014 | precision see U1 |
| FR-008 same currency | Yes | T009 | |
| FR-009 date and source label | Yes | T014, T022 | |
| FR-010 weekends, step back | Yes | T018, T019 | |
| FR-011 errors do not crash | Yes | T011, T021, T022 | |
| FR-012 atomic cache save | Yes | T020, T021 | |
| FR-013 offer cached rate | Yes | T021, T022 | |
| FR-014 cache survives restart | Yes | T020, T031 | |
| FR-015 load on start/date/refresh, responsive | Partial | T014, T019 | see E3 |
| FR-016 command-line overrides | Yes | T013, T015 | |
| SC-002 round trip | Yes | T026 | |
| SC-003 no crash in error cases | Yes | T030, T031 | |
| SC-004 response time | Partial | T015 (timeout) | see E4 |

**Constrained-Field Coverage:**

| Field (`Entity.field`) | Canonical Location | Implementing Task IDs | Coverage / Consistency Notes |
|------------------------|--------------------|-----------------------|------------------------------|
| `Currency.Code` | data-model.md Currency | T003 | OK |
| `Currency.Nominal` | data-model.md Currency | T003 | OK |
| `Currency.RateInMdl` | data-model.md Currency | T003 | OK |
| `Currency.Name` | data-model.md Currency | — | not cited (E1-like, LOW: no constraint beyond non-empty, enforced by parser T010) |
| `RateSet.Currencies` | data-model.md RateSet | T004 | OK |
| `RateSet.RateDate`, `SourceName`, `RetrievedAt`, `IsFromCache` | data-model.md RateSet | — | E1 |
| `AmountValidationResult.Error` | data-model.md AmountValidationResult | T016 | OK, rules match FR-003 |
| `AmountValidationResult.IsValid`, `Amount` | data-model.md AmountValidationResult | — | E2 |
| `ConversionResult.ConvertedAmount` | data-model.md ConversionResult | T009 | OK |
| `ConversionResult.DirectRate`, `ReverseRate` | data-model.md ConversionResult | — | E2 |
| `RateLoadResult.Status` | data-model.md RateLoadResult | T012 | OK |

**Constitution Alignment Issues:** none. The XML parser is in Infrastructure (principle II); money is
`decimal` (V); tests are a separate phase but required and planned (VI).

**Unmapped Tasks:** T002 (gitignore) and T033–T035 (documentation) — housekeeping, acceptable.

**Metrics:**

- Total Requirements: 16 FR + 5 SC
- Total Tasks: 35
- Coverage: 16/16 FR with ≥ 1 task (2 partial)
- Ambiguity Count: 1
- Duplication Count: 1
- Critical Issues Count: 0

## Remediation (applied 2026-12-02, approved by the user)

| ID | Resolution |
|----|------------|
| E1 | T004 cites all `RateSet` fields; T020 cites `RateSet.IsFromCache` |
| E2 | T009 cites `ConversionResult.DirectRate`/`ReverseRate`; T016 cites `AmountValidationResult.IsValid`/`Amount` |
| E3 | T014 includes `IsLoading`, `StatusText` and disabled Convert while loading (FR-015) |
| E4 | plan.md Technical Context notes that stepping back is limited to dates without rates |
| F1 | spec.md US2 scenario 2 now says "preceding Friday" |
| U1 | spec.md FR-007 states 4 decimals for unit rates |
| D1 | kept intentionally |

## Next Actions

No CRITICAL issues; implementation may start after the HIGH/MEDIUM items are fixed. Proposed
remediation: E1, E2 (add citations to tasks), E3 (loading state in T014), F1 and U1 (wording in
spec.md), E4 (note in plan constraints).
