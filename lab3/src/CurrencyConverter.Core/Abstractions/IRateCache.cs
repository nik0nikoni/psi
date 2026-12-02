using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Core.Abstractions;

public interface IRateCache
{
    // Returns null when there is no usable cache.
    RateSet? Load();

    void Save(RateSet rates);
}
