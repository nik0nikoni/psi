namespace CurrencyConverter.Infrastructure.Configuration;

// Command line: [--source-url <base address>] [--data <folder>]; used by end-to-end tests.
public sealed record AppOptions(Uri SourceUrl, string DataFolder)
{
    public const string CacheFileName = "rates-cache.json";

    public static Uri DefaultSourceUrl { get; } = new("https://www.bnm.md/");

    public static string DefaultDataFolder =>
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "CurrencyConverter");

    public string CacheFile => Path.Combine(DataFolder, CacheFileName);

    public static AppOptions Parse(IReadOnlyList<string> args, string defaultDataFolder)
    {
        var sourceUrl = DefaultSourceUrl;
        var dataFolder = defaultDataFolder;

        for (var i = 0; i < args.Count - 1; i++)
        {
            var value = args[i + 1];
            switch (args[i])
            {
                case "--source-url" when TryParseHttpUri(value, out var uri):
                    sourceUrl = uri;
                    i++;
                    break;
                case "--data" when !string.IsNullOrWhiteSpace(value) && !value.StartsWith("--", StringComparison.Ordinal):
                    dataFolder = Path.GetFullPath(value);
                    i++;
                    break;
            }
        }

        return new AppOptions(sourceUrl, dataFolder);
    }

    private static bool TryParseHttpUri(string value, out Uri uri)
    {
        // A trailing slash keeps the base path when relative request paths are combined with it.
        var text = value.EndsWith('/') ? value : value + "/";
        if (Uri.TryCreate(text, UriKind.Absolute, out var parsed)
            && (parsed.Scheme == Uri.UriSchemeHttp || parsed.Scheme == Uri.UriSchemeHttps))
        {
            uri = parsed;
            return true;
        }

        uri = DefaultSourceUrl;
        return false;
    }
}
