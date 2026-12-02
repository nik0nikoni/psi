namespace CurrencyConverter.Core.Exceptions;

public sealed class MalformedRatesException : RateSourceException
{
    public MalformedRatesException(string message, Exception? innerException = null)
        : base(message, innerException)
    {
    }
}
