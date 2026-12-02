using CurrencyConverter.Core.Abstractions;
using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Core.Services;

public sealed class RateService : IRateService
{
    private readonly IRateSource _source;

    public RateService(IRateSource source)
    {
        _source = source;
    }

    public async Task<RateLoadResult> LoadAsync(DateOnly requestedDate, CancellationToken cancellationToken = default)
    {
        var rates = await _source.GetRatesAsync(requestedDate, cancellationToken);
        return rates is null
            ? RateLoadResult.NotFound(requestedDate)
            : RateLoadResult.Loaded(requestedDate, rates);
    }
}
