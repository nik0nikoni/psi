# Contract: main window and command line

## Command line

```text
CurrencyConverter.Wpf.exe [--source-url <http(s) base address>] [--data <folder>]
```

Unknown arguments are ignored; a missing value after a flag is ignored.

## Window elements

Window title «Конвертер валют». `AutomationId` values are used by E2E tests.

| Element | AutomationId | Behaviour |
|---|---|---|
| Amount text box | `AmountBox` | free text; validated on Convert |
| Source currency combo | `FromCurrency` | items `CODE — Name`; default `EUR` |
| Target currency combo | `ToCurrency` | default `MDL` |
| Swap button «⇄» | `SwapButton` | swaps the two selections and clears the result |
| Rate date picker | `RateDate` | default today; dates after today are blocked; change reloads rates |
| Refresh button «Обновить курсы» | `RefreshButton` | reloads rates for the selected date |
| Convert button «Конвертировать» | `ConvertButton` | enabled when amount non-empty, both currencies chosen, rates loaded, not loading |
| Result text | `ResultText` | `100 EUR = 2 013,12 MDL` |
| Unit rates text | `UnitRatesText` | `1 EUR = 20,1312 MDL · 1 MDL = 0,0497 EUR` |
| Amount error text | `AmountError` | empty or a validation message |
| Rate info text | `RateInfoText` | `Курс на 02.12.2026 · Источник: National Bank of Moldova (bnm.md)` (+ ` · из кэша`) |
| Notice text | `NoticeText` | fallback/offline/cache-save notices, empty otherwise |
| Status text | `StatusText` | `Загрузка курсов…` while loading, error when no rates |

## Messages (Russian)

| Situation | Text |
|---|---|
| Empty amount | «Введите сумму.» |
| Not a number | «Сумма должна быть числом, например 100 или 12,5.» |
| Not positive | «Сумма должна быть больше нуля.» |
| Too large | «Слишком большая сумма (не более 15 цифр в целой части).» |
| Too many decimals | «Не более 4 знаков после запятой.» |
| Other date used | «На {requested} курс не опубликован, показан курс на {actual}.» |
| Source failed, cache exists (dialog) | «Не удалось получить курсы: {reason}\n\nИспользовать сохранённый курс на {date}?» |
| Using cache | «Нет связи с источником, используется сохранённый курс на {date}.» |
| Source failed, no cache / declined | «Не удалось получить курсы: {reason}. Проверьте подключение и нажмите «Обновить курсы».» |
| No rates in 10 days | «Курсы на {requested} и 10 предыдущих дней не найдены.» |
| Cache save failed | «Курсы загружены, но не сохранены в кэш: {reason}» |
| Same currency | no special message; result equals amount |
