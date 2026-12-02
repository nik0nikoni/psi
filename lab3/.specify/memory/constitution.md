# Currency Converter Constitution

## Core Principles

### I. Specification Before Code

Every behaviour of the application is first described in `specs/` and only then implemented.
The implementing agent works from `tasks.md`; it MUST NOT add features absent from the
specification. Any deviation between the code and the specification MUST be either fixed in the
code or recorded in `REPORT.md` together with the reason.

Rationale: the laboratory work checks that a specification written for one agent can be executed
by another one, so the specification is the source of truth.

### II. Layered Architecture and SOLID

The solution is split into `Core`, `Infrastructure`, `Presentation` and a desktop UI project, with
dependencies pointing inwards: `Wpf → Presentation → Core ← Infrastructure`.

- `Core` MUST NOT reference the UI framework, HTTP, the file system or serialization libraries.
- `Presentation` (view models) MUST NOT reference the UI framework.
- Each type has a single responsibility; collaborators are consumed through interfaces.
- Dependencies are wired manually in the application entry point (composition root); a DI
  container MUST NOT be used.

Rationale: the core logic stays testable without a window, network or disk, and the data source
or UI can be replaced without touching verified code.

### III. Side Effects Behind Interfaces

Network access, the rate cache file, the current date/time and user dialogs MUST be hidden behind
interfaces defined in `Core` or `Presentation`. Infrastructure errors (network failure, timeout,
malformed response, locked or corrupted cache) MUST be translated into domain exceptions with
messages a user can understand.

Rationale: every failure mode required by the brief can then be reproduced in a unit test.

### IV. Never Crash, Always Explain

The application MUST NOT terminate because of a missing network, an empty or malformed response,
invalid user input or a broken cache file. Every such situation results in a clear message in the
window, and whenever the user sees a rate that is not for the requested date (fallback to an
earlier date or to the cache) the window MUST say so and show the actual rate date.

Rationale: robustness requirements are acceptance criteria of the brief.

### V. Exact Money Arithmetic

Amounts and exchange rates MUST be represented with `decimal`; `double`/`float` are forbidden for
money. Conversions are computed through the base currency (MDL) using each currency's nominal, and
results are rounded only for display.

Rationale: binary floating point introduces visible rounding errors in currency conversion.

### VI. Tested by One Command

Parsing of the source response, conversion in both directions, handling of empty or malformed
responses, input validation and the cache MUST be covered by unit tests that run offline.
View models are checked against the acceptance criteria by UI tests; end-to-end tests start the
real application against a local fake source. All tests MUST run with a single `dotnet test`
from the `lab3/` folder.

Rationale: the brief requires reproducible local tests documented in the README.

## Technology Constraints

- Language and runtime: C#, .NET 10 (`net10.0`; desktop project `net10.0-windows`).
- UI: WPF with the MVVM pattern.
- Data source: official XML rates of the National Bank of Moldova (BNM),
  `https://www.bnm.md/en/official_exchange_rates?get_xml=1&date=DD.MM.YYYY`. No API keys.
- Cache: a local JSON file written atomically (temporary file + replace).
- Tests: xUnit and NSubstitute; FlaUI for end-to-end tests.
- No third-party packages beyond those listed above without updating this constitution.

## Development Workflow

- Work lives in the `lab3/` folder of the course repository; the folder is treated as the
  repository root mentioned in the brief.
- Each stage has its own branch: `lab3-specs`, `lab3-implementation`, `lab3-tests`,
  `lab3-report`. Changes reach `main` only through a Pull Request.
- Specification artifacts are committed before any implementation commit.
- Commits follow Conventional Commits and show the process: one meaningful change per commit,
  pushed after each commit; force pushes are forbidden.
- `dotnet test` is run after every implementation step.

## Governance

This constitution supersedes other practices for the `lab3/` project; the repository-wide
`AGENTS.md` still applies where it does not conflict. Amendments are made through
`/speckit-constitution`, recorded with a version bump (MAJOR for removed or redefined principles,
MINOR for new principles or sections, PATCH for wording) and committed separately. Every Pull
Request and the `/speckit-analyze` report MUST check compliance with these principles; any
justified violation is listed in the plan's Complexity Tracking table.

**Version**: 1.0.0 | **Ratified**: 2026-12-02 | **Last Amended**: 2026-12-02
