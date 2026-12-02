using CurrencyConverter.Core.Abstractions;
using CurrencyConverter.Core.Exceptions;
using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Core.Services;

public sealed class RateService : IRateService
{
    public const int MaxAttempts = 10;

    private readonly IRateSource _source;
    private readonly IRateCache _cache;

    public RateService(IRateSource source, IRateCache cache)
    {
        _source = source;
        _cache = cache;
    }

    public async Task<RateLoadResult> LoadAsync(DateOnly requestedDate, CancellationToken cancellationToken = default)
    {
        var date = ToWorkingDay(requestedDate);
        try
        {
            for (var attempt = 0; attempt < MaxAttempts; attempt++, date = date.AddDays(-1))
            {
                var rates = await _source.GetRatesAsync(date, cancellationToken);
                if (rates is not null)
                {
                    return RateLoadResult.Loaded(requestedDate, rates, TrySave(rates));
                }
            }
        }
        catch (RateSourceException exception)
        {
            return RateLoadResult.SourceFailed(requestedDate, exception.Message, _cache.Load());
        }

        return RateLoadResult.NotFound(requestedDate);
    }

    // BNM does not publish on weekends but labels Friday's rates with the weekend date, so Friday is asked directly.
    private static DateOnly ToWorkingDay(DateOnly date) => date.DayOfWeek switch
    {
        DayOfWeek.Saturday => date.AddDays(-1),
        DayOfWeek.Sunday => date.AddDays(-2),
        _ => date,
    };

    // A cache write failure must not hide freshly loaded rates; it is only reported.
    private string? TrySave(RateSet rates)
    {
        try
        {
            _cache.Save(rates);
            return null;
        }
        catch (RateCacheException exception)
        {
            return exception.Message;
        }
    }
}
