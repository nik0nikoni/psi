using System.Text.Json;
using FlaUI.Core.Tools;

// The tests start real windows and share the keyboard and mouse, so they must not run in parallel.
[assembly: CollectionBehavior(DisableTestParallelization = true)]

namespace CurrencyConverter.E2ETests;

public sealed class ApplicationE2ETests : IDisposable
{
    private readonly string _dataDirectory = Path.Combine(Path.GetTempPath(), "cc-e2e-" + Guid.NewGuid().ToString("N"));

    public ApplicationE2ETests()
    {
        Directory.CreateDirectory(_dataDirectory);
    }

    private string CacheFile => Path.Combine(_dataDirectory, "rates-cache.json");

    public void Dispose()
    {
        try
        {
            Directory.Delete(_dataDirectory, recursive: true);
        }
        catch (IOException)
        {
            // The application may still be releasing the folder; the temp folder is cleaned by the OS.
        }
    }

    [Fact]
    public void Convert_BothDirections_ShowsResultRateDateAndSource()
    {
        using var server = new FakeBnmServer();
        using var session = ApplicationSession.Start(server.BaseUrl, _dataDirectory);
        var window = session.GetMainWindow();
        window.WaitUntilRatesLoaded();

        Assert.StartsWith("EUR", window.FromCurrency);
        Assert.StartsWith("MDL", window.ToCurrency);
        Assert.Matches(@"^Курс на \d\d\.\d\d\.\d{4} · Источник: National Bank of Moldova \(bnm\.md\)$", window.RateInfoText);

        window.EnterAmount("100");
        window.Convert();
        Assert.Equal("100 EUR = 2 015,00 MDL", window.ResultText);
        Assert.Equal("1 EUR = 20,1500 MDL · 1 MDL = 0,0496 EUR", window.UnitRatesText);

        window.SwapButton.Invoke();
        window.EnterAmount("2015");
        window.Convert();
        Assert.Equal("2 015 MDL = 100,00 EUR", window.ResultText);
    }

    [Fact]
    public void InvalidAmount_ShowsErrorWithoutResult()
    {
        using var server = new FakeBnmServer();
        using var session = ApplicationSession.Start(server.BaseUrl, _dataDirectory);
        var window = session.GetMainWindow();
        window.WaitUntilRatesLoaded();

        Assert.False(window.ConvertButton.IsEnabled);

        window.EnterAmount("-5");
        window.Convert();
        Assert.Equal("Сумма должна быть больше нуля.", window.AmountError);
        Assert.Empty(window.ResultText);

        window.EnterAmount("abc");
        window.Convert();
        Assert.Equal("Сумма должна быть числом, например 100 или 12,5.", window.AmountError);
        Assert.Empty(window.ResultText);
        Assert.False(session.HasExited);
    }

    [Fact]
    public void DateWithoutRates_UsesEarlierDateAndSaysSo()
    {
        using var server = new FakeBnmServer(missingFirstRequests: 1);
        using var session = ApplicationSession.Start(server.BaseUrl, _dataDirectory);
        var window = session.GetMainWindow();
        window.WaitUntilRatesLoaded();

        var requested = server.RequestedDates;
        Assert.Equal(2, requested.Count);
        Assert.Contains($"показан курс на {requested[1]}.", window.NoticeText);
        Assert.StartsWith($"Курс на {requested[1]}", window.RateInfoText);
    }

    [Fact]
    public void SundayTypedInDatePicker_RequestsFridayAndSaysSo()
    {
        using var server = new FakeBnmServer();
        using var session = ApplicationSession.Start(server.BaseUrl, _dataDirectory);
        var window = session.GetMainWindow();
        window.WaitUntilRatesLoaded();

        window.TypeRateDate("29.11.2026");

        Retry.WhileFalse(() => window.RateInfoText.StartsWith("Курс на 27.11.2026", StringComparison.Ordinal), ApplicationSession.Timeout, throwOnTimeout: true);
        Assert.Equal("На 29.11.2026 курс не опубликован, показан курс на 27.11.2026.", window.NoticeText);
        Assert.DoesNotContain("29.11.2026", server.RequestedDates);
    }

    [Fact]
    public void FutureDateTypedInDatePicker_IsNotRequested()
    {
        using var server = new FakeBnmServer();
        using var session = ApplicationSession.Start(server.BaseUrl, _dataDirectory);
        var window = session.GetMainWindow();
        window.WaitUntilRatesLoaded();
        var future = DateTime.Today.AddDays(30).ToString("dd.MM.yyyy");

        window.TypeRateDate(future);
        Thread.Sleep(1000);

        Assert.False(session.HasExited);
        Assert.DoesNotContain(future, server.RequestedDates);
        Assert.Equal(DateTime.Today.ToString("dd.MM.yyyy"), window.RateDateText);
    }

    [Fact]
    public void CachedRates_SurviveRestart_AndAreOfferedWhenSourceIsUnreachable()
    {
        string rateDate;
        using (var server = new FakeBnmServer())
        {
            using var firstRun = ApplicationSession.Start(server.BaseUrl, _dataDirectory);
            firstRun.GetMainWindow().WaitUntilRatesLoaded();
            rateDate = server.RequestedDates.Single();
        }

        Assert.True(File.Exists(CacheFile));
        using (var json = JsonDocument.Parse(File.ReadAllText(CacheFile)))
        {
            Assert.Equal(41, json.RootElement.GetProperty("currencies").GetArrayLength());
        }

        // Nothing listens on this port: the source is unreachable, as without network.
        var unreachable = $"http://localhost:{FakeBnmServer.GetFreePort()}/";
        using var secondRun = ApplicationSession.Start(unreachable, _dataDirectory);
        var window = secondRun.GetMainWindow();

        var dialogText = window.WaitForMessageBox().FindAllDescendants().Select(element => element.Name).ToList();
        Assert.Contains(dialogText, text => text.Contains($"Использовать сохранённый курс на {rateDate}?"));
        window.AnswerMessageBox(yes: true);

        window.WaitUntilRatesLoaded();
        Assert.EndsWith("· из кэша", window.RateInfoText);
        Assert.Equal($"Нет связи с источником, используется сохранённый курс на {rateDate}.", window.NoticeText);

        window.EnterAmount("100");
        window.Convert();
        Assert.Equal("100 EUR = 2 015,00 MDL", window.ResultText);
    }

    [Fact]
    public void SourceUnreachableWithoutCache_ShowsMessageAndKeepsRunning()
    {
        var unreachable = $"http://localhost:{FakeBnmServer.GetFreePort()}/";
        using var session = ApplicationSession.Start(unreachable, _dataDirectory);
        var window = session.GetMainWindow();

        window.WaitUntilStatus(status => status.StartsWith("Не удалось получить курсы", StringComparison.Ordinal));

        Assert.Contains("нет связи с сервером bnm.md", window.StatusText);
        Assert.False(window.ConvertButton.IsEnabled);
        Assert.False(Retry.WhileFalse(() => session.HasExited, TimeSpan.FromSeconds(1)).Result);
    }
}
