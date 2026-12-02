using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Core.Abstractions;

public interface IRateSource
{
    // Returns null when the source has no rates for the date; throws RateSourceException when it cannot be used.
    Task<RateSet?> GetRatesAsync(DateOnly date, CancellationToken cancellationToken);
}
