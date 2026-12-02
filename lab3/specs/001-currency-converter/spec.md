# Feature Specification: Desktop Currency Converter

**Feature Branch**: `lab3-specs`

**Created**: 2026-12-02

**Status**: Draft

**Input**: User description: "Desktop currency converter with a graphical interface. The user enters an amount, chooses the source and target currencies and gets the converted amount using the official exchange rate of the National Bank of Moldova for a chosen date. The window shows the result, the rate date and the data source. The application must survive a missing network (offer the last cached rate with its date), weekends and holidays (use the last published rate and say so), invalid input (negative, zero, letters, empty), identical currencies, and must keep the last successful response in a local cache that survives restarts."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Convert an amount at the official rate (Priority: P1)

A user opens the application, types an amount, picks the
currency they have and the currency they want, presses **Convert** and sees the converted amount
together with the date of the rate and the name of the data source. The user can swap the two
currencies with one click to convert in the opposite direction.

**Why this priority**: this is the whole purpose of the application; without it nothing else
has value.

**Independent Test**: with the official rates for one date available, enter `100`, choose
`EUR → MDL`, press **Convert** and compare the shown result with `100 × EUR rate`; then swap and
compare with `100 / EUR rate`.

**Acceptance Scenarios**:

1. **Given** rates for the selected date are loaded, **When** the user enters `100`, selects
   `EUR` → `MDL` and presses **Convert**, **Then** the window shows `100 EUR = <100 × EUR rate> MDL`,
   the rate date and the source "National Bank of Moldova (bnm.md)".
2. **Given** a result for `EUR → MDL` is shown, **When** the user presses **Swap** and then
   **Convert**, **Then** the result is `100 MDL = <100 / EUR rate> EUR`.
3. **Given** rates are loaded, **When** the user converts between two foreign currencies
   (e.g. `USD → EUR`), **Then** the result equals the amount converted through MDL using both
   rates and their nominals.
4. **Given** a currency is quoted per 10 or 100 units (nominal > 1, e.g. `HUF`), **When** it is
   converted, **Then** the nominal is taken into account.
5. **Given** the same currency is chosen in both lists, **When** the user presses **Convert**,
   **Then** the result equals the entered amount with rate 1 and no error is shown.
6. **Given** the amount is empty or a currency is not chosen, **Then** the **Convert** button is
   disabled.

---

### User Story 2 - Rates for a chosen date, including weekends and holidays (Priority: P2)

The user picks a date (today by default). The application loads the official rates for that
date. When the National Bank did not publish rates for that date (weekend, public holiday, not
yet published today), the application uses the latest earlier published rates and clearly tells
the user which date the shown rate belongs to.

**Why this priority**: correctness of the rate date is the second most visible property of the
result and is an explicit requirement of the brief.

**Independent Test**: with a fake source that has no rates for a Sunday, choose that Sunday and
check that the result uses Friday's rate and that the notice names Friday's date.

**Acceptance Scenarios**:

1. **Given** the selected date is a working day with published rates, **When** rates load,
   **Then** the shown rate date equals the selected date and no notice is displayed.
2. **Given** the selected date is a Saturday or Sunday, **When** rates load, **Then** the rates
   of the preceding Friday are used and a notice says that the rate of that day is shown.
3. **Given** the source returns an empty answer (no answer, "not found" or no currencies) for the
   selected date, **When** rates load, **Then** the application steps back one day at a time (at
   most 10 days) to the last date with rates and shows a notice with that date.
4. **Given** no rates are found within 10 days, **Then** the user sees a clear error message and
   the application keeps running.
5. The date picker does not allow dates in the future.

---

### User Story 3 - Work offline with the cached rate (Priority: P3)

Every successfully loaded set of rates is stored locally. When the network is unavailable (or
the source answers with an error or malformed data), the application does not crash; it tells
the user that the source is unreachable and, if a cached set exists, offers to work with it,
showing the cached rate date. The cache survives restarting the application.

**Why this priority**: robustness is mandatory, but it builds on stories 1 and 2.

**Independent Test**: load rates once, close the application, disconnect the network (or point
the application to an unreachable source), start it again and check that the user is offered
the cached rate with its date and can convert with it.

**Acceptance Scenarios**:

1. **Given** the source is unreachable and a cached set exists, **When** rates are loaded,
   **Then** the user is asked whether to use the cached rate of `<cached date>`; on "yes" the
   cached rates are used and the window states that the rate is from the cache with its date.
2. **Given** the user answers "no", **Then** no rates are loaded, the **Convert** button stays
   disabled and the window shows that rates are unavailable; the user can retry by choosing the
   date again or pressing **Refresh**.
3. **Given** the source is unreachable and there is no cache, **Then** the user sees a clear
   message that rates cannot be loaded and the application keeps running.
4. **Given** rates were loaded successfully, **When** the application is restarted, **Then** the
   previously cached set is still available.
5. **Given** the cache file is missing or corrupted, **Then** it is treated as "no cache" without
   crashing.

---

### User Story 4 - Invalid input is rejected (Priority: P2)

When the user enters something that is not a positive number, the application explains the
problem next to the amount and does not perform the conversion.

**Why this priority**: required by the brief and protects the result from nonsense values.

**Independent Test**: type `-5`, `0`, `abc`, an empty value and a number with too many digits
one after another and check that each produces an error message and no result.

**Acceptance Scenarios**:

1. **Given** the amount is `-5`, `0`, `abc`, `1,2,3` or only spaces, **When** the user presses
   **Convert** (or the button would be pressed), **Then** an error message explains the problem
   and no result is shown.
2. **Given** the amount uses either a comma or a dot as decimal separator (`12,5` or `12.5`),
   **Then** both are accepted.
3. **Given** a previous result is shown and the user enters an invalid amount and presses
   **Convert**, **Then** the old result is cleared and the error is shown.

### Edge Cases

- The source answers with HTTP 404 for dates without rates (future dates, not yet published).
- The source answers on weekends with the previous working day's rates labelled with the
  requested date; the application must not present them as rates published on that weekend day.
- The answer is not valid XML, has no currencies, has a rate that is not a positive number or a
  nominal that is not a positive integer: the whole answer is treated as malformed.
- Duplicate currency codes in one answer: the first occurrence is used.
- Very large amounts (more than 15 integer digits) are rejected as invalid input.
- The request takes longer than 10 seconds: it is treated as "source unreachable".
- The cache file is locked by another program while saving: the failure is reported in the window
  but the loaded rates are still used.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The application MUST provide a graphical window with an amount field, a source
  currency list, a target currency list, a rate date picker, **Swap**, **Refresh** and **Convert**
  buttons, a result area, a rate date and source label and a notice area.
- **FR-002**: The **Convert** button MUST be disabled until the amount field is not empty, both
  currencies are selected and rates are loaded.
- **FR-003**: The amount MUST be a number greater than zero with at most 15 integer digits and at
  most 4 fractional digits; both comma and dot are accepted as decimal separator; leading and
  trailing spaces are ignored. Otherwise the conversion MUST NOT be performed and a message MUST
  name the problem (empty, not a number, not positive, too large).
- **FR-004**: The application MUST obtain rates from the official XML of the National Bank of
  Moldova for the selected date.
- **FR-005**: The currency lists MUST contain every currency of the loaded rate set plus the
  Moldovan leu (MDL), shown as `CODE — Name` and sorted by code; by default the source is `EUR`
  and the target `MDL` when available.
- **FR-006**: Conversion MUST compute `amount × (rateFrom / nominalFrom) / (rateTo / nominalTo)`,
  with MDL having rate 1 and nominal 1, using exact decimal arithmetic; the result is shown
  rounded to 2 decimals (4 decimals for results below 1).
- **FR-007**: Along with the result the window MUST show the direct and reverse unit rates
  (`1 EUR = x MDL`, `1 MDL = y EUR`), each with 4 decimals.
- **FR-008**: Converting a currency to itself MUST return the entered amount without error.
- **FR-009**: The window MUST always show the date of the rate in use and the source name
  "National Bank of Moldova (bnm.md)"; when the cache is used the label MUST say so.
- **FR-010**: For a Saturday or Sunday the application MUST use the preceding Friday; for any
  date without rates (not found, empty answer) it MUST step back one day at a time, at most 10
  days, and MUST show a notice naming the actual rate date.
- **FR-011**: Network errors, timeouts (10 s), server errors and malformed answers MUST NOT crash
  the application; they MUST produce a clear message.
- **FR-012**: Every successfully loaded rate set MUST be saved locally immediately, replacing the
  previous one, in a way that a crash during saving does not destroy the previous cache.
- **FR-013**: When the source cannot be reached or answers with malformed data, and a cached set
  exists, the application MUST offer to use it (showing its date); when the user accepts, the
  cached set is used and labelled as cached.
- **FR-014**: The cache MUST survive restarting the application; a missing or corrupted cache is
  treated as absent.
- **FR-015**: Rates MUST be loaded at start-up (for today) and whenever the date changes or
  **Refresh** is pressed; the interface MUST stay responsive while loading.
- **FR-016**: For automated tests the application MUST accept `--source-url <base address>` and
  `--data <folder>` command-line arguments that override the source address and the cache folder.

### Key Entities

- **Currency**: code (3 letters), name, nominal (units per quoted value), rate in MDL.
- **Rate set**: the date the rates are valid for, the source name, the list of currencies, the
  moment it was retrieved and whether it comes from the cache.
- **Conversion request**: amount, source currency, target currency.
- **Conversion result**: converted amount, direct unit rate, reverse unit rate, rate set used.
- **Rate cache**: the last successfully retrieved rate set, stored on the user's computer.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user converts an amount in at most 3 actions after start-up (type amount, choose
  target currency, press Convert) when the default source currency suits them.
- **SC-002**: For every currency of a published rate set, converting X from A to B and the result
  back from B to A returns X within 0.01.
- **SC-003**: In 100% of the error situations listed in the brief (no network, weekend/holiday,
  invalid input, identical currencies, restart with cache) the application stays open and shows
  a message or a result.
- **SC-004**: Rates for a date are displayed within 5 seconds on a normal connection; with no
  network the user gets a message within 11 seconds.
- **SC-005**: After a successful load and a restart without network, the cached rate and its date
  are offered on the first attempt.

## Assumptions

- The data source is the National Bank of Moldova (official, free, no key); all rates are quoted
  against MDL. Choosing it over a commercial API is explained in `REPORT.md`.
- The source answers with HTTP 404 for future dates and dates not yet published, and on weekends
  answers with the preceding working day's rates; holidays are detected only by an empty answer.
- One cached rate set (the last successful one) is enough; a history of rates is out of scope.
- The interface language is Russian; currency names are taken from the English feed.
- The application targets Windows desktop users; mobile and web versions are out of scope.
