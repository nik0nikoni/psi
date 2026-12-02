using CurrencyConverter.Infrastructure.Configuration;

namespace CurrencyConverter.UnitTests.Configuration;

public class AppOptionsTests
{
    private const string DefaultFolder = @"C:\Default";

    [Fact]
    public void Parse_NoArguments_UsesBnmAndDefaultFolder()
    {
        var options = AppOptions.Parse([], DefaultFolder);

        Assert.Equal(new Uri("https://www.bnm.md/"), options.SourceUrl);
        Assert.Equal(DefaultFolder, options.DataFolder);
        Assert.Equal(Path.Combine(DefaultFolder, "rates-cache.json"), options.CacheFile);
    }

    [Fact]
    public void Parse_SourceUrlAndData_OverrideDefaults()
    {
        var options = AppOptions.Parse(["--source-url", "http://127.0.0.1:5000/bnm", "--data", @"C:\Temp\cc"], DefaultFolder);

        Assert.Equal(new Uri("http://127.0.0.1:5000/bnm/"), options.SourceUrl);
        Assert.Equal(@"C:\Temp\cc", options.DataFolder);
    }

    [Theory]
    [InlineData("ftp://example.com")]
    [InlineData("not a url")]
    public void Parse_InvalidSourceUrl_IsIgnored(string url)
    {
        Assert.Equal(AppOptions.DefaultSourceUrl, AppOptions.Parse(["--source-url", url], DefaultFolder).SourceUrl);
    }

    [Fact]
    public void Parse_FlagWithoutValue_IsIgnored()
    {
        var options = AppOptions.Parse(["--data", "--source-url"], DefaultFolder);

        Assert.Equal(DefaultFolder, options.DataFolder);
        Assert.Equal(AppOptions.DefaultSourceUrl, options.SourceUrl);
    }

    [Fact]
    public void Parse_UnknownArguments_AreIgnored()
    {
        var options = AppOptions.Parse(["--verbose", "x", "--data", @"C:\Data"], DefaultFolder);

        Assert.Equal(@"C:\Data", options.DataFolder);
    }
}
