using CurrencyConverter.Core.Exceptions;
using CurrencyConverter.Infrastructure.Caching;
using static CurrencyConverter.UnitTests.TestRates;

namespace CurrencyConverter.UnitTests.Caching;

public sealed class JsonRateCacheTests : IDisposable
{
    private readonly string _folder = Path.Combine(Path.GetTempPath(), "cc-cache-" + Guid.NewGuid().ToString("N"));

    private string CacheFile => Path.Combine(_folder, "rates-cache.json");

    public void Dispose()
    {
        if (Directory.Exists(_folder))
        {
            Directory.Delete(_folder, recursive: true);
        }
    }

    [Fact]
    public void Load_NoFile_ReturnsNull()
    {
        Assert.Null(new JsonRateCache(CacheFile).Load());
    }

    [Fact]
    public void SaveThenLoad_InNewInstance_RestoresRatesMarkedAsCached()
    {
        var rates = Create(new DateOnly(2026, 12, 2));
        new JsonRateCache(CacheFile).Save(rates);

        // A new instance models an application restart.
        var loaded = new JsonRateCache(CacheFile).Load()!;

        Assert.True(loaded.IsFromCache);
        Assert.Equal(rates.RateDate, loaded.RateDate);
        Assert.Equal(rates.SourceName, loaded.SourceName);
        Assert.Equal(rates.RetrievedAt, loaded.RetrievedAt);
        Assert.Equal(rates.Currencies, loaded.Currencies);
    }

    [Fact]
    public void Save_CreatesFolderAndLeavesNoTemporaryFile()
    {
        new JsonRateCache(CacheFile).Save(Create(new DateOnly(2026, 12, 2)));

        Assert.True(File.Exists(CacheFile));
        Assert.False(File.Exists(CacheFile + ".tmp"));
    }

    [Fact]
    public void Save_WritesOnlyDocumentedFields()
    {
        new JsonRateCache(CacheFile).Save(Create(new DateOnly(2026, 12, 2)));

        var json = File.ReadAllText(CacheFile);

        Assert.Contains("\"rateDate\": \"2026-12-02\"", json);
        Assert.Contains("\"rateInMdl\": 20.1312", json);
        Assert.DoesNotContain("isValid", json, StringComparison.OrdinalIgnoreCase);
        Assert.DoesNotContain("isFromCache", json, StringComparison.OrdinalIgnoreCase);
    }

    [Fact]
    public void Save_Twice_KeepsOnlyLastRates()
    {
        var cache = new JsonRateCache(CacheFile);
        cache.Save(Create(new DateOnly(2026, 12, 1)));
        cache.Save(Create(new DateOnly(2026, 12, 2)));

        Assert.Equal(new DateOnly(2026, 12, 2), cache.Load()!.RateDate);
    }

    [Theory]
    [InlineData("")]
    [InlineData("not json")]
    [InlineData("{\"rateDate\":\"2026-12-02\",\"currencies\":[]}")]
    [InlineData("{\"rateDate\":\"2026-12-02\",\"sourceName\":\"BNM\",\"currencies\":[{\"code\":\"EUR\",\"nominal\":0,\"rateInMdl\":20}]}")]
    [InlineData("{\"rateDate\":\"yesterday\"}")]
    public void Load_CorruptedFile_ReturnsNull(string content)
    {
        Directory.CreateDirectory(_folder);
        File.WriteAllText(CacheFile, content);

        Assert.Null(new JsonRateCache(CacheFile).Load());
    }

    [Fact]
    public void Save_TargetLocked_ThrowsRateCacheExceptionAndKeepsOldContent()
    {
        var cache = new JsonRateCache(CacheFile);
        cache.Save(Create(new DateOnly(2026, 12, 1)));

        using (new FileStream(CacheFile, FileMode.Open, FileAccess.Read, FileShare.None))
        {
            var exception = Assert.Throws<RateCacheException>(() => cache.Save(Create(new DateOnly(2026, 12, 2))));
            Assert.Contains("rates-cache.json", exception.Message);
        }

        Assert.Equal(new DateOnly(2026, 12, 1), cache.Load()!.RateDate);
        Assert.False(File.Exists(CacheFile + ".tmp"));
    }
}
