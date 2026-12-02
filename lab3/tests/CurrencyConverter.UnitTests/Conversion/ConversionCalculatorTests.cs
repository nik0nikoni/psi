using CurrencyConverter.Core.Conversion;
using CurrencyConverter.Core.Models;
using CurrencyConverter.Infrastructure.Bnm;
using static CurrencyConverter.UnitTests.TestRates;

namespace CurrencyConverter.UnitTests.Conversion;

public class ConversionCalculatorTests
{
    private readonly ConversionCalculator _calculator = new();

    [Fact]
    public void Convert_ForeignToMdl_MultipliesByRate()
    {
        var result = _calculator.Convert(100m, Eur, Currency.Mdl);

        Assert.Equal(2013.12m, result.ConvertedAmount);
        Assert.Equal(20.1312m, result.DirectRate);
    }

    [Fact]
    public void Convert_MdlToForeign_DividesByRate()
    {
        var result = _calculator.Convert(2013.12m, Currency.Mdl, Eur);

        Assert.Equal(100m, result.ConvertedAmount);
        Assert.Equal(1m / 20.1312m, result.DirectRate);
    }

    [Fact]
    public void Convert_ReverseRateIsInverseOfDirectRate()
    {
        var result = _calculator.Convert(1m, Usd, Eur);

        Assert.Equal(1m, decimal.Round(result.DirectRate * result.ReverseRate, 20));
        Assert.Equal(Eur.UnitRate / Usd.UnitRate, result.ReverseRate);
    }

    [Fact]
    public void Convert_CrossRate_GoesThroughMdl()
    {
        var result = _calculator.Convert(100m, Usd, Eur);

        Assert.Equal(100m * 18.3536m / 20.1312m, result.ConvertedAmount);
    }

    [Fact]
    public void Convert_CurrencyQuotedPer100Units_UsesNominal()
    {
        var result = _calculator.Convert(10000m, Huf, Currency.Mdl);

        Assert.Equal(546.50m, result.ConvertedAmount);
    }

    [Fact]
    public void Convert_SameCurrency_ReturnsAmountWithRateOne()
    {
        var result = _calculator.Convert(123.45m, Eur, Eur);

        Assert.Equal(123.45m, result.ConvertedAmount);
        Assert.Equal(1m, result.DirectRate);
        Assert.Equal(1m, result.ReverseRate);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-1)]
    public void Convert_NonPositiveAmount_Throws(int amount)
    {
        Assert.Throws<ArgumentOutOfRangeException>(() => _calculator.Convert(amount, Eur, Currency.Mdl));
    }

    [Fact]
    public void Convert_LargestAllowedAmount_DoesNotOverflow()
    {
        var uzs = new Currency("UZS", "Uzbekistan Sum", 100, 0.1534m);

        var result = _calculator.Convert(999_999_999_999_999.9999m, new Currency("XDR", "SDR", 1, 24.7469m), uzs);

        Assert.True(result.ConvertedAmount > 0);
    }

    // SC-002: X converted A → B and back B → A returns X within 0.01 for every published currency.
    [Fact]
    public void Convert_RoundTripForEveryPairOfRealRates_ReturnsOriginalAmount()
    {
        var currencies = new BnmXmlParser().Parse(ReadSample(), RetrievedAt)!.Currencies;

        foreach (var from in currencies)
        {
            foreach (var to in currencies)
            {
                var there = _calculator.Convert(1234.56m, from, to).ConvertedAmount;
                var back = _calculator.Convert(there, to, from).ConvertedAmount;

                Assert.True(Math.Abs(back - 1234.56m) < 0.01m, $"{from.Code} → {to.Code} → {from.Code}: {back}");
            }
        }
    }
}
