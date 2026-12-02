namespace CurrencyConverter.Core.Models;

public enum AmountError
{
    None,
    Empty,
    NotANumber,
    NotPositive,
    TooLarge,
    TooManyDecimals,
}

public sealed record AmountValidationResult(bool IsValid, decimal Amount, AmountError Error)
{
    public static AmountValidationResult Valid(decimal amount) => new(true, amount, AmountError.None);

    public static AmountValidationResult Invalid(AmountError error) => new(false, 0m, error);
}
