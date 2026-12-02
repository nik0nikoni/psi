using CurrencyConverter.Core.Models;
using CurrencyConverter.Core.Validation;

namespace CurrencyConverter.UnitTests.Validation;

public class AmountValidatorTests
{
    private readonly AmountValidator _validator = new();

    [Theory]
    [InlineData("100", "100")]
    [InlineData("12,5", "12.5")]
    [InlineData("12.5", "12.5")]
    [InlineData("  7 ", "7")]
    [InlineData("0,01", "0.01")]
    [InlineData(",5", "0.5")]
    [InlineData("5,", "5")]
    [InlineData("007", "7")]
    [InlineData("1.1234", "1.1234")]
    [InlineData("1.12340", "1.1234")]
    [InlineData("999999999999999", "999999999999999")]
    public void Validate_PositiveNumber_IsValid(string input, string expected)
    {
        var result = _validator.Validate(input);

        Assert.True(result.IsValid);
        Assert.Equal(AmountError.None, result.Error);
        Assert.Equal(decimal.Parse(expected, System.Globalization.CultureInfo.InvariantCulture), result.Amount);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   ")]
    public void Validate_Empty_ReturnsEmpty(string? input)
    {
        Assert.Equal(AmountError.Empty, _validator.Validate(input).Error);
    }

    [Theory]
    [InlineData("abc")]
    [InlineData("12a")]
    [InlineData("1,2,3")]
    [InlineData("1.2.3")]
    [InlineData("1 000")]
    [InlineData("1e5")]
    [InlineData("+5")]
    [InlineData(",")]
    [InlineData("-")]
    [InlineData("--5")]
    public void Validate_NotANumber_ReturnsNotANumber(string input)
    {
        var result = _validator.Validate(input);

        Assert.False(result.IsValid);
        Assert.Equal(AmountError.NotANumber, result.Error);
    }

    [Theory]
    [InlineData("0")]
    [InlineData("0,00")]
    [InlineData("-5")]
    [InlineData("-0.5")]
    [InlineData("-1234567890123456789")]
    public void Validate_ZeroOrNegative_ReturnsNotPositive(string input)
    {
        Assert.Equal(AmountError.NotPositive, _validator.Validate(input).Error);
    }

    [Fact]
    public void Validate_MoreThan15IntegerDigits_ReturnsTooLarge()
    {
        Assert.Equal(AmountError.TooLarge, _validator.Validate("1234567890123456").Error);
    }

    [Fact]
    public void Validate_MoreThan4Decimals_ReturnsTooManyDecimals()
    {
        Assert.Equal(AmountError.TooManyDecimals, _validator.Validate("1,12345").Error);
    }
}
