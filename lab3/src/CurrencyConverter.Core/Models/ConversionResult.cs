namespace CurrencyConverter.Core.Models;

public sealed record ConversionResult(
    decimal Amount,
    Currency From,
    Currency To,
    decimal ConvertedAmount,
    decimal DirectRate,
    decimal ReverseRate);
