using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Presentation.ViewModels;

public sealed class CurrencyOption
{
    public CurrencyOption(Currency currency)
    {
        Currency = currency;
    }

    public Currency Currency { get; }

    public string Code => Currency.Code;

    public string Display => $"{Currency.Code} — {Currency.Name}";

    public override string ToString() => Display;
}
