using System.Globalization;
using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Core.Validation;

// Accepts a positive number with a comma or a dot as decimal separator and no thousands separators.
public sealed class AmountValidator
{
    public const int MaxIntegerDigits = 15;
    public const int MaxFractionDigits = 4;

    public AmountValidationResult Validate(string? input)
    {
        var text = input?.Trim() ?? string.Empty;
        if (text.Length == 0)
        {
            return AmountValidationResult.Invalid(AmountError.Empty);
        }

        var negative = text.StartsWith('-');
        var digits = negative ? text[1..] : text;
        var parts = digits.Split(',', '.');
        if (parts.Length > 2 || parts.Any(part => !part.All(char.IsAsciiDigit)) || parts[0].Length == 0 && (parts.Length == 1 || parts[1].Length == 0))
        {
            return AmountValidationResult.Invalid(AmountError.NotANumber);
        }

        var integerPart = parts[0].TrimStart('0');
        var fractionPart = parts.Length == 2 ? parts[1] : string.Empty;
        if (integerPart.Length > MaxIntegerDigits)
        {
            return AmountValidationResult.Invalid(negative ? AmountError.NotPositive : AmountError.TooLarge);
        }

        var value = decimal.Parse(
            $"{(integerPart.Length == 0 ? "0" : integerPart)}.{(fractionPart.Length == 0 ? "0" : fractionPart)}",
            NumberStyles.AllowDecimalPoint,
            CultureInfo.InvariantCulture);

        if (negative || value == 0m)
        {
            return AmountValidationResult.Invalid(AmountError.NotPositive);
        }

        if (fractionPart.TrimEnd('0').Length > MaxFractionDigits)
        {
            return AmountValidationResult.Invalid(AmountError.TooManyDecimals);
        }

        return AmountValidationResult.Valid(value);
    }
}
