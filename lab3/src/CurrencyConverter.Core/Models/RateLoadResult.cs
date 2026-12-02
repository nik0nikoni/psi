namespace CurrencyConverter.Core.Models;

public enum RateLoadStatus
{
    Loaded,
    NotFound,
    SourceFailed,
}

public sealed record RateLoadResult
{
    private RateLoadResult(RateLoadStatus status, DateOnly requestedDate)
    {
        Status = status;
        RequestedDate = requestedDate;
    }

    public RateLoadStatus Status { get; }

    public DateOnly RequestedDate { get; }

    public RateSet? Rates { get; private init; }

    public RateSet? CachedRates { get; private init; }

    public string? ErrorMessage { get; private init; }

    public bool CacheSaveFailed { get; private init; }

    public bool IsDifferentDate => Rates is not null && Rates.RateDate != RequestedDate;

    public static RateLoadResult Loaded(DateOnly requestedDate, RateSet rates, string? cacheError = null) =>
        new(RateLoadStatus.Loaded, requestedDate)
        {
            Rates = rates,
            CacheSaveFailed = cacheError is not null,
            ErrorMessage = cacheError,
        };

    public static RateLoadResult NotFound(DateOnly requestedDate) =>
        new(RateLoadStatus.NotFound, requestedDate);

    public static RateLoadResult SourceFailed(DateOnly requestedDate, string errorMessage, RateSet? cachedRates) =>
        new(RateLoadStatus.SourceFailed, requestedDate)
        {
            ErrorMessage = errorMessage,
            CachedRates = cachedRates,
        };
}
