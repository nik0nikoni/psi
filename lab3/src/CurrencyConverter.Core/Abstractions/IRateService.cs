using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Core.Abstractions;

public interface IRateService
{
    Task<RateLoadResult> LoadAsync(DateOnly requestedDate, CancellationToken cancellationToken = default);
}
