using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Core.Conversion;

// Every BNM rate is quoted in MDL, so any pair is converted as a cross rate through MDL.
public sealed class ConversionCalculator
{
    public ConversionResult Convert(decimal amount, Currency from, Currency to)
    {
        ArgumentNullException.ThrowIfNull(from);
        ArgumentNullException.ThrowIfNull(to);
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(amount);

        if (string.Equals(from.Code, to.Code, StringComparison.OrdinalIgnoreCase))
        {
            return new ConversionResult(amount, from, to, amount, 1m, 1m);
        }

        var converted = amount * from.UnitRate / to.UnitRate;
        var direct = from.UnitRate / to.UnitRate;
        var reverse = to.UnitRate / from.UnitRate;
        return new ConversionResult(amount, from, to, converted, direct, reverse);
    }
}
