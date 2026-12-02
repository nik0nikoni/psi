using CurrencyConverter.Core.Abstractions;
using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Core.Services;

public sealed class RateService : IRateService
{
    public const int MaxAttempts = 10;

    private readonly IRateSource _source;

    public RateService(IRateSource source)
    {
        _source = source;
    }

    public async Task<RateLoadResult> LoadAsync(DateOnly requestedDate, CancellationToken cancellationToken = default)
    {
        var date = ToWorkingDay(requestedDate);
        for (var attempt = 0; attempt < MaxAttempts; attempt++, date = date.AddDays(-1))
        {
            var rates = await _source.GetRatesAsync(date, cancellationToken);
            if (rates is not null)
            {
                return RateLoadResult.Loaded(requestedDate, rates);
            }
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
}
