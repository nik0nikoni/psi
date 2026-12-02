using System.Net;
using System.Text;
using CurrencyConverter.Core.Abstractions;
using CurrencyConverter.Core.Exceptions;
using CurrencyConverter.Infrastructure.Bnm;
using NSubstitute;
using static CurrencyConverter.UnitTests.TestRates;

namespace CurrencyConverter.UnitTests.Bnm;

public class BnmRateSourceTests
{
    private static readonly DateOnly Date = new(2026, 12, 2);

    [Fact]
    public async Task GetRates_RequestsBnmXmlForTheDate()
    {
        var handler = new FakeHandler(_ => Respond(HttpStatusCode.OK, ReadSample()));

        await CreateSource(handler).GetRatesAsync(Date, CancellationToken.None);

        Assert.Equal(
            "https://www.bnm.md/en/official_exchange_rates?get_xml=1&date=02.12.2026",
            handler.RequestedUris.Single().ToString());
    }

    [Fact]
    public async Task GetRates_CustomBaseAddressWithPath_IsKept()
    {
        var handler = new FakeHandler(_ => Respond(HttpStatusCode.OK, ReadSample()));

        await CreateSource(handler, "http://127.0.0.1:5000/bnm/").GetRatesAsync(Date, CancellationToken.None);

        Assert.StartsWith("http://127.0.0.1:5000/bnm/en/official_exchange_rates?", handler.RequestedUris.Single().ToString());
    }

    [Fact]
    public async Task GetRates_Ok_ReturnsParsedRatesWithClockTime()
    {
        var rates = await CreateSource(new FakeHandler(_ => Respond(HttpStatusCode.OK, ReadSample())))
            .GetRatesAsync(Date, CancellationToken.None);

        Assert.NotNull(rates);
        Assert.Equal(Date, rates.RateDate);
        Assert.Equal(RetrievedAt, rates.RetrievedAt);
    }

    [Fact]
    public async Task GetRates_NotFound_ReturnsNull()
    {
        var rates = await CreateSource(new FakeHandler(_ => Respond(HttpStatusCode.NotFound, string.Empty)))
            .GetRatesAsync(Date, CancellationToken.None);

        Assert.Null(rates);
    }

    [Fact]
    public async Task GetRates_EmptyBody_ReturnsNull()
    {
        var rates = await CreateSource(new FakeHandler(_ => Respond(HttpStatusCode.OK, string.Empty)))
            .GetRatesAsync(Date, CancellationToken.None);

        Assert.Null(rates);
    }

    [Theory]
    [InlineData(HttpStatusCode.InternalServerError)]
    [InlineData(HttpStatusCode.ServiceUnavailable)]
    [InlineData(HttpStatusCode.Forbidden)]
    public async Task GetRates_ServerError_ThrowsUnavailable(HttpStatusCode status)
    {
        var source = CreateSource(new FakeHandler(_ => Respond(status, "error")));

        var exception = await Assert.ThrowsAsync<RateSourceUnavailableException>(() => source.GetRatesAsync(Date, CancellationToken.None));
        Assert.Contains(((int)status).ToString(), exception.Message);
    }

    [Fact]
    public async Task GetRates_NetworkError_ThrowsUnavailable()
    {
        var source = CreateSource(new FakeHandler(_ => throw new HttpRequestException("No such host is known.")));

        await Assert.ThrowsAsync<RateSourceUnavailableException>(() => source.GetRatesAsync(Date, CancellationToken.None));
    }

    [Fact]
    public async Task GetRates_Timeout_ThrowsUnavailable()
    {
        var source = CreateSource(new FakeHandler(_ => throw new TaskCanceledException("timeout")));

        await Assert.ThrowsAsync<RateSourceUnavailableException>(() => source.GetRatesAsync(Date, CancellationToken.None));
    }

    [Fact]
    public async Task GetRates_CancelledByCaller_IsNotReportedAsUnavailable()
    {
        using var cancellation = new CancellationTokenSource();
        cancellation.Cancel();
        var source = CreateSource(new FakeHandler(_ => Respond(HttpStatusCode.OK, ReadSample())));

        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => source.GetRatesAsync(Date, cancellation.Token));
    }

    [Fact]
    public async Task GetRates_MalformedBody_ThrowsMalformed()
    {
        var source = CreateSource(new FakeHandler(_ => Respond(HttpStatusCode.OK, "<html>maintenance</html>")));

        await Assert.ThrowsAsync<MalformedRatesException>(() => source.GetRatesAsync(Date, CancellationToken.None));
    }

    private static BnmRateSource CreateSource(FakeHandler handler, string baseAddress = "https://www.bnm.md/")
    {
        var clock = Substitute.For<IClock>();
        clock.Now.Returns(RetrievedAt);
        return new BnmRateSource(new HttpClient(handler), new Uri(baseAddress), new BnmXmlParser(), clock);
    }

    private static HttpResponseMessage Respond(HttpStatusCode status, string body) =>
        new(status) { Content = new StringContent(body, Encoding.UTF8, "text/xml") };

    private sealed class FakeHandler : HttpMessageHandler
    {
        private readonly Func<HttpRequestMessage, HttpResponseMessage> _respond;

        public FakeHandler(Func<HttpRequestMessage, HttpResponseMessage> respond)
        {
            _respond = respond;
        }

        public List<Uri> RequestedUris { get; } = [];

        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();
            RequestedUris.Add(request.RequestUri!);
            return Task.FromResult(_respond(request));
        }
    }
}
