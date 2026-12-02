using CurrencyConverter.Core.Abstractions;

namespace CurrencyConverter.Infrastructure.Time;

public sealed class SystemClock : IClock
{
    public DateOnly Today => DateOnly.FromDateTime(DateTime.Now);

    public DateTimeOffset Now => DateTimeOffset.Now;
}
