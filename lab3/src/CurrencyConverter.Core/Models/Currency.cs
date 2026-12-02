namespace CurrencyConverter.Core.Models;

// Rates are quoted as MDL for Nominal units (e.g. 100 HUF), so UnitRate is the price of one unit.
public sealed record Currency(string Code, string Name, int Nominal, decimal RateInMdl)
{
    public static Currency Mdl { get; } = new("MDL", "Moldovan Leu", 1, 1m);

    public decimal UnitRate => RateInMdl / Nominal;
}
