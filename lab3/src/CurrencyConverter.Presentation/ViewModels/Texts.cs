using System.Globalization;
using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Presentation.ViewModels;

// User-facing texts and number formatting (contracts/ui-and-cli.md).
public static class Texts
{
    public const string WindowTitle = "Конвертер валют";
    public const string Loading = "Загрузка курсов…";
    public const string ErrorTitle = "Ошибка";

    public static CultureInfo Culture { get; } = CultureInfo.GetCultureInfo("ru-RU");

    public static string Date(DateOnly date) => date.ToString("dd.MM.yyyy", CultureInfo.InvariantCulture);

    public static string Money(decimal value) =>
        value.ToString(Math.Abs(value) < 1m ? "N4" : "N2", Culture);

    public static string Rate(decimal value) => value.ToString("N4", Culture);

    public static string InputAmount(decimal value) => value.ToString("#,0.####", Culture);

    public static string Result(ConversionResult result) =>
        $"{InputAmount(result.Amount)} {result.From.Code} = {Money(result.ConvertedAmount)} {result.To.Code}";

    public static string UnitRates(ConversionResult result) =>
        $"1 {result.From.Code} = {Rate(result.DirectRate)} {result.To.Code} · 1 {result.To.Code} = {Rate(result.ReverseRate)} {result.From.Code}";

    public static string RateInfo(RateSet rates) =>
        $"Курс на {Date(rates.RateDate)} · Источник: {rates.SourceName}" + (rates.IsFromCache ? " · из кэша" : string.Empty);

    public static string OtherDateUsed(DateOnly requested, DateOnly actual) =>
        $"На {Date(requested)} курс не опубликован, показан курс на {Date(actual)}.";

    public static string NotFound(DateOnly requested) =>
        $"Курсы на {Date(requested)} и 10 предыдущих дней не найдены.";

    public static string SourceFailed(string reason) =>
        $"Не удалось получить курсы: {reason}. Проверьте подключение и нажмите «Обновить курсы».";

    public static string OfferCache(string reason, DateOnly cachedDate) =>
        $"Не удалось получить курсы: {reason}\n\nИспользовать сохранённый курс на {Date(cachedDate)}?";

    public static string UsingCache(DateOnly cachedDate) =>
        $"Нет связи с источником, используется сохранённый курс на {Date(cachedDate)}.";

    public static string CacheSaveFailed(string reason) =>
        $"Курсы загружены, но не сохранены в кэш: {reason}";

    public static string AmountErrorMessage(AmountError error) => error switch
    {
        AmountError.Empty => "Введите сумму.",
        AmountError.NotANumber => "Сумма должна быть числом, например 100 или 12,5.",
        AmountError.NotPositive => "Сумма должна быть больше нуля.",
        AmountError.TooLarge => "Слишком большая сумма (не более 15 цифр в целой части).",
        AmountError.TooManyDecimals => "Не более 4 знаков после запятой.",
        _ => string.Empty,
    };

    public static string Unexpected(string message) => $"Непредвиденная ошибка: {message}";
}
