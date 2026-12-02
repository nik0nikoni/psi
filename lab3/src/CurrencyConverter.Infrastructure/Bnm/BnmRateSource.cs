using System.Globalization;
using System.Net;
using CurrencyConverter.Core.Abstractions;
using CurrencyConverter.Core.Exceptions;
using CurrencyConverter.Core.Models;

namespace CurrencyConverter.Infrastructure.Bnm;

public sealed class BnmRateSource : IRateSource
{
    private readonly HttpClient _httpClient;
    private readonly Uri _baseAddress;
    private readonly BnmXmlParser _parser;
    private readonly IClock _clock;

    public BnmRateSource(HttpClient httpClient, Uri baseAddress, BnmXmlParser parser, IClock clock)
    {
        _httpClient = httpClient;
        _baseAddress = baseAddress;
        _parser = parser;
        _clock = clock;
    }

    public Uri BuildRequestUri(DateOnly date) =>
        new(_baseAddress, $"en/official_exchange_rates?get_xml=1&date={date.ToString("dd.MM.yyyy", CultureInfo.InvariantCulture)}");

    public async Task<RateSet?> GetRatesAsync(DateOnly date, CancellationToken cancellationToken)
    {
        string body;
        try
        {
            using var response = await _httpClient.GetAsync(BuildRequestUri(date), cancellationToken);

            // BNM answers 404 for dates without published rates (future dates, not yet published today).
            if (response.StatusCode == HttpStatusCode.NotFound)
            {
                return null;
            }

            if (!response.IsSuccessStatusCode)
            {
                throw new RateSourceUnavailableException($"сервер bnm.md ответил ошибкой {(int)response.StatusCode}");
            }

            body = await response.Content.ReadAsStringAsync(cancellationToken);
        }
        catch (HttpRequestException exception)
        {
            throw new RateSourceUnavailableException("нет связи с сервером bnm.md", exception);
        }
        catch (TaskCanceledException exception) when (!cancellationToken.IsCancellationRequested)
        {
            throw new RateSourceUnavailableException("сервер bnm.md не ответил вовремя", exception);
        }

        return _parser.Parse(body, _clock.Now);
    }
}
