namespace CurrencyConverter.Core.Exceptions;

public sealed class RateCacheException : Exception
{
    public RateCacheException(string message, Exception? innerException = null)
        : base(message, innerException)
    {
    }
}
