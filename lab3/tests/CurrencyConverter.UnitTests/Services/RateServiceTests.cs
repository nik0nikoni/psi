using CurrencyConverter.Core.Abstractions;
using CurrencyConverter.Core.Exceptions;
using CurrencyConverter.Core.Models;
using CurrencyConverter.Core.Services;
using NSubstitute;
using NSubstitute.ExceptionExtensions;
using static CurrencyConverter.UnitTests.TestRates;

namespace CurrencyConverter.UnitTests.Services;

public class RateServiceTests
{
    private static readonly DateOnly Wednesday = new(2026, 12, 2);
    private static readonly DateOnly Friday = new(2026, 11, 27);
    private static readonly DateOnly Saturday = new(2026, 11, 28);
    private static readonly DateOnly Sunday = new(2026, 11, 29);

    private readonly IRateSource _source = Substitute.For<IRateSource>();
    private readonly IRateCache _cache = Substitute.For<IRateCache>();
    private readonly RateService _service;

    public RateServiceTests()
    {
        _source.GetRatesAsync(Arg.Any<DateOnly>(), Arg.Any<CancellationToken>()).Returns((RateSet?)null);
        _service = new RateService(_source, _cache);
    }

    [Fact]
    public async Task Load_WorkingDayWithRates_ReturnsLoadedForThatDate()
    {
        var rates = Create(Wednesday);
        _source.GetRatesAsync(Wednesday, Arg.Any<CancellationToken>()).Returns(rates);

        var result = await _service.LoadAsync(Wednesday);

        Assert.Equal(RateLoadStatus.Loaded, result.Status);
        Assert.Same(rates, result.Rates);
        Assert.False(result.IsDifferentDate);
        Assert.False(result.CacheSaveFailed);
    }

    [Fact]
    public async Task Load_Success_SavesRatesToCache()
    {
        var rates = Create(Wednesday);
        _source.GetRatesAsync(Wednesday, Arg.Any<CancellationToken>()).Returns(rates);

        await _service.LoadAsync(Wednesday);

        _cache.Received(1).Save(rates);
    }

    [Theory]
    [MemberData(nameof(WeekendDays))]
    public async Task Load_Weekend_RequestsPrecedingFridayAndReportsOtherDate(DateOnly weekendDay)
    {
        _source.GetRatesAsync(Friday, Arg.Any<CancellationToken>()).Returns(Create(Friday));

        var result = await _service.LoadAsync(weekendDay);

        await _source.DidNotReceive().GetRatesAsync(weekendDay, Arg.Any<CancellationToken>());
        Assert.Equal(Friday, result.Rates!.RateDate);
        Assert.Equal(weekendDay, result.RequestedDate);
        Assert.True(result.IsDifferentDate);
    }

    public static TheoryData<DateOnly> WeekendDays => new() { Saturday, Sunday };

    [Fact]
    public async Task Load_NoRatesForDate_StepsBackToLastPublishedDay()
    {
        var holiday = new DateOnly(2026, 12, 25);
        var lastPublished = new DateOnly(2026, 12, 23);
        _source.GetRatesAsync(lastPublished, Arg.Any<CancellationToken>()).Returns(Create(lastPublished));

        var result = await _service.LoadAsync(holiday);

        Assert.Equal(RateLoadStatus.Loaded, result.Status);
        Assert.Equal(lastPublished, result.Rates!.RateDate);
        Assert.True(result.IsDifferentDate);
        await _source.Received(1).GetRatesAsync(new DateOnly(2026, 12, 24), Arg.Any<CancellationToken>());
    }

    [Fact]
    public async Task Load_NoRatesForTenDays_ReturnsNotFoundAfterTenRequests()
    {
        var result = await _service.LoadAsync(Wednesday);

        Assert.Equal(RateLoadStatus.NotFound, result.Status);
        Assert.Null(result.Rates);
        await _source.ReceivedWithAnyArgs(RateService.MaxAttempts).GetRatesAsync(default, default);
        _cache.DidNotReceiveWithAnyArgs().Save(default!);
    }

    [Fact]
    public async Task Load_SourceUnavailable_ReturnsSourceFailedWithCachedRates()
    {
        var cached = Create(Friday).AsCached();
        _source.GetRatesAsync(Wednesday, Arg.Any<CancellationToken>()).ThrowsAsync(new RateSourceUnavailableException("нет связи"));
        _cache.Load().Returns(cached);

        var result = await _service.LoadAsync(Wednesday);

        Assert.Equal(RateLoadStatus.SourceFailed, result.Status);
        Assert.Equal("нет связи", result.ErrorMessage);
        Assert.Same(cached, result.CachedRates);
        Assert.Null(result.Rates);
    }

    [Fact]
    public async Task Load_MalformedAnswerWithoutCache_ReturnsSourceFailedWithoutCachedRates()
    {
        _source.GetRatesAsync(Wednesday, Arg.Any<CancellationToken>()).ThrowsAsync(new MalformedRatesException("не XML"));
        _cache.Load().Returns((RateSet?)null);

        var result = await _service.LoadAsync(Wednesday);

        Assert.Equal(RateLoadStatus.SourceFailed, result.Status);
        Assert.Null(result.CachedRates);
    }

    [Fact]
    public async Task Load_SourceFailsWhileSteppingBack_StopsAndReturnsSourceFailed()
    {
        _source.GetRatesAsync(new DateOnly(2026, 12, 1), Arg.Any<CancellationToken>()).ThrowsAsync(new RateSourceUnavailableException("нет связи"));

        var result = await _service.LoadAsync(Wednesday);

        Assert.Equal(RateLoadStatus.SourceFailed, result.Status);
        await _source.ReceivedWithAnyArgs(2).GetRatesAsync(default, default);
    }

    [Fact]
    public async Task Load_CacheSaveFails_StillReturnsLoadedRatesAndReportsFailure()
    {
        var rates = Create(Wednesday);
        _source.GetRatesAsync(Wednesday, Arg.Any<CancellationToken>()).Returns(rates);
        _cache.When(cache => cache.Save(rates)).Throw(new RateCacheException("файл занят"));

        var result = await _service.LoadAsync(Wednesday);

        Assert.Equal(RateLoadStatus.Loaded, result.Status);
        Assert.Same(rates, result.Rates);
        Assert.True(result.CacheSaveFailed);
        Assert.Equal("файл занят", result.ErrorMessage);
    }
}
