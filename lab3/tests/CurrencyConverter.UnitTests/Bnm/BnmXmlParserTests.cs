using CurrencyConverter.Core.Exceptions;
using CurrencyConverter.Infrastructure.Bnm;
using static CurrencyConverter.UnitTests.TestRates;

namespace CurrencyConverter.UnitTests.Bnm;

public class BnmXmlParserTests
{
    private readonly BnmXmlParser _parser = new();

    [Fact]
    public void Parse_RealBnmAnswer_ReadsDateCurrenciesAndAddsMdl()
    {
        var rates = _parser.Parse(ReadSample(), RetrievedAt)!;

        Assert.Equal(new DateOnly(2026, 12, 2), rates.RateDate);
        Assert.Equal(41, rates.Currencies.Count);
        Assert.Equal(20.1500m, rates.Find("EUR")!.RateInMdl);
        Assert.Equal(1m, rates.Find("MDL")!.UnitRate);
        Assert.Equal("National Bank of Moldova (bnm.md)", rates.SourceName);
        Assert.Equal(RetrievedAt, rates.RetrievedAt);
        Assert.False(rates.IsFromCache);
    }

    [Fact]
    public void Parse_RealBnmAnswer_KeepsNominalForCurrenciesQuotedPer100Units()
    {
        var huf = _parser.Parse(ReadSample(), RetrievedAt)!.Find("HUF")!;

        Assert.Equal(100, huf.Nominal);
        Assert.Equal(huf.RateInMdl / 100, huf.UnitRate);
    }

    [Fact]
    public void Parse_CurrenciesAreSortedByCode()
    {
        var codes = _parser.Parse(ReadSample(), RetrievedAt)!.Currencies.Select(c => c.Code).ToList();

        Assert.Equal(codes.OrderBy(c => c, StringComparer.Ordinal), codes);
    }

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    public void Parse_EmptyBody_ReturnsNull(string body)
    {
        Assert.Null(_parser.Parse(body, RetrievedAt));
    }

    [Fact]
    public void Parse_ValCursWithoutCurrencies_ReturnsNull()
    {
        Assert.Null(_parser.Parse(Xml("28.11.2026"), RetrievedAt));
    }

    [Theory]
    [InlineData("<html><body>Not found</body>")]
    [InlineData("not xml at all")]
    [InlineData("<Rates Date=\"02.12.2026\"><Valute /></Rates>")]
    public void Parse_NotBnmXml_ThrowsMalformed(string body)
    {
        Assert.Throws<MalformedRatesException>(() => _parser.Parse(body, RetrievedAt));
    }

    [Theory]
    [InlineData("")]
    [InlineData("2026-12-02")]
    [InlineData("31.02.2026")]
    public void Parse_InvalidDate_ThrowsMalformed(string date)
    {
        var xml = Xml(date, Valute("EUR", "1", "20.1312"));

        Assert.Throws<MalformedRatesException>(() => _parser.Parse(xml, RetrievedAt));
    }

    [Theory]
    [InlineData("EU", "1", "20.1312")]
    [InlineData("EUR", "0", "20.1312")]
    [InlineData("EUR", "-1", "20.1312")]
    [InlineData("EUR", "1.5", "20.1312")]
    [InlineData("EUR", "1", "0")]
    [InlineData("EUR", "1", "-20.1312")]
    [InlineData("EUR", "1", "20,1312")]
    [InlineData("EUR", "1", "abc")]
    public void Parse_InvalidCurrency_ThrowsMalformed(string code, string nominal, string value)
    {
        var xml = Xml("02.12.2026", Valute(code, nominal, value));

        Assert.Throws<MalformedRatesException>(() => _parser.Parse(xml, RetrievedAt));
    }

    [Fact]
    public void Parse_DuplicateCode_FirstOccurrenceWins()
    {
        var xml = Xml("02.12.2026", Valute("EUR", "1", "20.1312"), Valute("EUR", "1", "99"));

        var rates = _parser.Parse(xml, RetrievedAt)!;

        Assert.Equal(20.1312m, rates.Find("EUR")!.RateInMdl);
        Assert.Equal(2, rates.Currencies.Count);
    }

    [Fact]
    public void Parse_LowerCaseCodeAndEmptyName_AreNormalized()
    {
        var xml = Xml("02.12.2026", Valute(" eur ", "1", "20.1312", name: ""));

        var eur = _parser.Parse(xml, RetrievedAt)!.Find("EUR")!;

        Assert.Equal("EUR", eur.Code);
        Assert.Equal("EUR", eur.Name);
    }
}
