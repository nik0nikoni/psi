# Quickstart: Desktop Currency Converter

## Prerequisites

- Windows 10/11, .NET SDK 10.0
- Internet access for live rates (not needed for tests)

## Build, run, test (from `lab3/`)

```bash
dotnet build
dotnet run --project src/CurrencyConverter.Wpf
dotnet test
```

## Validation scenarios

| # | Steps | Expected |
|---|---|---|
| 1 | Start, enter `100`, `EUR → MDL`, Convert | `100 EUR = …` equal to 100 × EUR rate; rate date and source shown |
| 2 | Press ⇄, Convert | reverse result `100 MDL = …`; unit rates show both directions |
| 3 | Choose `EUR → EUR`, Convert | result equals 100, no error |
| 4 | Enter `-5`, `0`, `abc`, empty | error under the amount, no result; Convert disabled for empty |
| 5 | Pick last Sunday | notice: rate of the preceding Friday is shown |
| 6 | Convert once, close, disconnect network (or run with `--source-url http://127.0.0.1:9`), start | dialog offers the cached rate with its date; after "Да" conversion works and label says «из кэша» |
| 7 | Same as 6 but delete `%LOCALAPPDATA%\CurrencyConverter\rates-cache.json` | message that rates cannot be loaded; app stays open |

See [contracts/ui-and-cli.md](contracts/ui-and-cli.md) for exact texts and
[contracts/bnm-xml-source.md](contracts/bnm-xml-source.md) for the source contract.
