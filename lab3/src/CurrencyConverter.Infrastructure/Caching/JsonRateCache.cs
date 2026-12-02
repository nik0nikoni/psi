using System.Text.Json;
using System.Text.Json.Serialization;
using CurrencyConverter.Core.Abstractions;
using CurrencyConverter.Core.Exceptions;
using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Infrastructure.Caching;

// Keeps the last successful rate set in a JSON file (contracts/rate-cache.md).
public sealed class JsonRateCache : IRateCache
{
    private static readonly JsonSerializerOptions SerializerOptions = new(JsonSerializerDefaults.Web) { WriteIndented = true };

    private readonly string _filePath;

    public JsonRateCache(string filePath)
    {
        _filePath = filePath;
    }

    public RateSet? Load()
    {
        try
        {
            if (!File.Exists(_filePath))
            {
                return null;
            }

            using var stream = new FileStream(_filePath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite);
            var document = JsonSerializer.Deserialize<CacheDocument>(stream, SerializerOptions);
            return document?.ToRateSet();
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException or JsonException or ArgumentException)
        {
            // A missing, locked or damaged cache is treated as no cache at all.
            return null;
        }
    }

    public void Save(RateSet rates)
    {
        var temporaryPath = _filePath + ".tmp";
        try
        {
            var folder = Path.GetDirectoryName(_filePath);
            if (!string.IsNullOrEmpty(folder))
            {
                Directory.CreateDirectory(folder);
            }

            // Written next to the target and moved over it, so a crash never leaves a half-written cache.
            File.WriteAllText(temporaryPath, JsonSerializer.Serialize(CacheDocument.From(rates), SerializerOptions));
            File.Move(temporaryPath, _filePath, overwrite: true);
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException)
        {
            TryDelete(temporaryPath);
            throw new RateCacheException($"файл {_filePath} недоступен для записи", exception);
        }
    }

    private static void TryDelete(string path)
    {
        try
        {
            File.Delete(path);
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException)
        {
            // The leftover temporary file is overwritten by the next save.
        }
    }

    private sealed record CacheDocument(DateOnly RateDate, string? SourceName, DateTimeOffset RetrievedAt, List<CacheCurrency>? Currencies)
    {
        public static CacheDocument From(RateSet rates) => new(
            rates.RateDate,
            rates.SourceName,
            rates.RetrievedAt,
            rates.Currencies.Select(currency => new CacheCurrency(currency.Code, currency.Name, currency.Nominal, currency.RateInMdl)).ToList());

        public RateSet? ToRateSet()
        {
            var currencies = (Currencies ?? [])
                .Where(currency => currency.IsValid)
                .Select(currency => new Currency(currency.Code!.ToUpperInvariant(), currency.Name ?? currency.Code!, currency.Nominal, currency.RateInMdl))
                .ToList();

            if (currencies.Count == 0 || string.IsNullOrWhiteSpace(SourceName))
            {
                return null;
            }

            return RateSet.Create(RateDate, SourceName, currencies, RetrievedAt).AsCached();
        }
    }

    private sealed record CacheCurrency(string? Code, string? Name, int Nominal, decimal RateInMdl)
    {
        [JsonIgnore]
        public bool IsValid => Code is { Length: 3 } && Nominal > 0 && RateInMdl > 0;
    }
}
