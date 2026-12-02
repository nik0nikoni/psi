namespace CurrencyConverter.Core.Exceptions;

public abstract class RateSourceException : Exception
{
    protected RateSourceException(string message, Exception? innerException = null)
        : base(message, innerException)
    {
    }
}
