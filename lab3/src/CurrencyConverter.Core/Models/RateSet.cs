namespace CurrencyConverter.Core.Models;

public sealed record RateSet
{
    public const string BnmSourceName = "National Bank of Moldova (bnm.md)";

    private RateSet(DateOnly rateDate, string sourceName, IReadOnlyList<Currency> currencies, DateTimeOffset retrievedAt, bool isFromCache)
    {
        RateDate = rateDate;
        SourceName = sourceName;
        Currencies = currencies;
        RetrievedAt = retrievedAt;
        IsFromCache = isFromCache;
    }

    public DateOnly RateDate { get; }

    public string SourceName { get; }

    public IReadOnlyList<Currency> Currencies { get; }

    public DateTimeOffset RetrievedAt { get; }

    public bool IsFromCache { get; }

    // Adds MDL (the base of all BNM rates) when absent and orders currencies by code.
    public static RateSet Create(DateOnly rateDate, string sourceName, IEnumerable<Currency> currencies, DateTimeOffset retrievedAt)
    {
        var list = currencies.ToList();
        if (list.Count == 0)
        {
            throw new ArgumentException("A rate set needs at least one currency.", nameof(currencies));
        }

        if (!list.Any(currency => currency.Code == Currency.Mdl.Code))
        {
            list.Add(Currency.Mdl);
        }

        var ordered = list.OrderBy(currency => currency.Code, StringComparer.Ordinal).ToList();
        return new RateSet(rateDate, sourceName, ordered, retrievedAt, isFromCache: false);
    }

    public RateSet AsCached() => new(RateDate, SourceName, Currencies, RetrievedAt, isFromCache: true);

    public Currency? Find(string code) =>
        Currencies.FirstOrDefault(currency => string.Equals(currency.Code, code, StringComparison.OrdinalIgnoreCase));
}
