# Contract: rate cache file

**Location**: `{dataFolder}/rates-cache.json`; `dataFolder` = `--data` value or
`%LOCALAPPDATA%\CurrencyConverter`. The folder is created on first save.

**Format** (UTF-8 JSON):

```json
{
  "rateDate": "2026-12-02",
  "sourceName": "National Bank of Moldova (bnm.md)",
  "retrievedAt": "2026-12-02T10:15:00+02:00",
  "currencies": [
    { "code": "EUR", "name": "Euro", "nominal": 1, "rateInMdl": 20.1312 }
  ]
}
```

**Rules**:

- `Save` writes `rates-cache.json.tmp`, then moves it over `rates-cache.json`; any IO or access
  error → `RateCacheException` with a user-readable message.
- `Load` returns `null` when the file is missing, cannot be read, is not valid JSON, or contains
  no valid currencies; the returned set has `IsFromCache = true`.
- Only the last successful set is kept.
