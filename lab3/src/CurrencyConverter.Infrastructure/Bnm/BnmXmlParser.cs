using System.Globalization;
using System.Xml;
using System.Xml.Linq;
using CurrencyConverter.Core.Exceptions;
using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Infrastructure.Bnm;

// Parses the official_exchange_rates XML of the National Bank of Moldova.
public sealed class BnmXmlParser
{
    private const string DateFormat = "dd.MM.yyyy";

    // Returns null when the answer contains no currencies (no rates for the date).
    public RateSet? Parse(string xml, DateTimeOffset retrievedAt)
    {
        if (string.IsNullOrWhiteSpace(xml))
        {
            return null;
        }

        XDocument document;
        try
        {
            document = XDocument.Parse(xml);
        }
        catch (XmlException exception)
        {
            throw new MalformedRatesException("ответ источника не является корректным XML", exception);
        }

        var root = document.Root;
        if (root is null || root.Name.LocalName != "ValCurs")
        {
            throw new MalformedRatesException("в ответе источника нет списка курсов ValCurs");
        }

        var rateDate = ParseDate((string?)root.Attribute("Date"));
        var valutes = root.Elements("Valute").ToList();
        if (valutes.Count == 0)
        {
            return null;
        }

        var currencies = new List<Currency>();
        foreach (var valute in valutes)
        {
            var currency = ParseCurrency(valute);
            if (!currencies.Any(existing => existing.Code == currency.Code))
            {
                currencies.Add(currency);
            }
        }

        return RateSet.Create(rateDate, RateSet.BnmSourceName, currencies, retrievedAt);
    }

    private static DateOnly ParseDate(string? text)
    {
        if (!DateOnly.TryParseExact(text?.Trim(), DateFormat, CultureInfo.InvariantCulture, DateTimeStyles.None, out var date))
        {
            throw new MalformedRatesException($"некорректная дата курса «{text}»");
        }

        return date;
    }

    private static Currency ParseCurrency(XElement valute)
    {
        var code = ((string?)valute.Element("CharCode"))?.Trim().ToUpperInvariant() ?? string.Empty;
        if (code.Length != 3 || !code.All(char.IsAsciiLetterUpper))
        {
            throw new MalformedRatesException($"некорректный код валюты «{code}»");
        }

        var nominalText = ((string?)valute.Element("Nominal"))?.Trim();
        if (!int.TryParse(nominalText, NumberStyles.None, CultureInfo.InvariantCulture, out var nominal) || nominal <= 0)
        {
            throw new MalformedRatesException($"некорректный номинал «{nominalText}» у валюты {code}");
        }

        var valueText = ((string?)valute.Element("Value"))?.Trim();
        if (!decimal.TryParse(valueText, NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out var value) || value <= 0)
        {
            throw new MalformedRatesException($"некорректный курс «{valueText}» у валюты {code}");
        }

        var name = ((string?)valute.Element("Name"))?.Trim();
        return new Currency(code, string.IsNullOrEmpty(name) ? code : name, nominal, value);
    }
}
