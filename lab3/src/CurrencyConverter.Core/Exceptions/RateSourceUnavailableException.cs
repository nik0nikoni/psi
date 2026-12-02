namespace CurrencyConverter.Core.Exceptions;

public sealed class RateSourceUnavailableException : RateSourceException
{
    public RateSourceUnavailableException(string message, Exception? innerException = null)
        : base(message, innerException)
    {
    }
}
