using CurrencyConverter.Core.Models;

namespace CurrencyConverter.UnitTests;

internal static class TestRates
{
    public static readonly DateTimeOffset RetrievedAt = new(2026, 12, 2, 10, 0, 0, TimeSpan.FromHours(2));

    public static readonly Currency Eur = new("EUR", "Euro", 1, 20.1312m);
    public static readonly Currency Usd = new("USD", "US Dollar", 1, 18.3536m);
    public static readonly Currency Huf = new("HUF", "Hungarian Forint", 100, 5.4650m);

    public static RateSet Create(DateOnly date) =>
        RateSet.Create(date, RateSet.BnmSourceName, [Eur, Usd, Huf], RetrievedAt);

    public static string ReadSample() =>
        File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "TestData", "bnm-2026-12-02.xml"));

    public static string Xml(string date, params string[] valutes) =>
        $"""<?xml version="1.0" encoding="UTF-8"?><ValCurs Date="{date}" name="Official exchange rate">{string.Concat(valutes)}</ValCurs>""";

    public static string Valute(string code, string nominal, string value, string name = "Name") =>
        $"<Valute ID=\"1\"><NumCode>000</NumCode><CharCode>{code}</CharCode><Nominal>{nominal}</Nominal><Name>{name}</Name><Value>{value}</Value></Valute>";
}
