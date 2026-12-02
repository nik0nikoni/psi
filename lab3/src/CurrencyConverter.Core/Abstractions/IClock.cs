namespace CurrencyConverter.Core.Abstractions;

public interface IClock
{
    DateOnly Today { get; }

    DateTimeOffset Now { get; }
}
