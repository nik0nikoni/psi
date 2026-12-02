using CurrencyConverter.Core.Abstractions;
using CurrencyConverter.Core.Conversion;
using CurrencyConverter.Core.Models;
using CurrencyConverter.Core.Validation;
using CurrencyConverter.Presentation.Abstractions;
using CurrencyConverter.Presentation.ViewModels;
using NSubstitute;
using NSubstitute.ExceptionExtensions;

namespace CurrencyConverter.UiTests;

// Acceptance scenarios of spec.md (US1–US4) checked on the view model without opening a window.
public class MainViewModelTests
{
    private static readonly DateOnly Today = new(2026, 12, 2);
    private static readonly DateOnly Friday = new(2026, 11, 27);

    private readonly IRateService _rateService = Substitute.For<IRateService>();
    private readonly IClock _clock = Substitute.For<IClock>();
    private readonly IUserDialogs _dialogs = Substitute.For<IUserDialogs>();
    private readonly MainViewModel _viewModel;

    public MainViewModelTests()
    {
        _clock.Today.Returns(Today);
        _rateService.LoadAsync(Arg.Any<DateOnly>(), Arg.Any<CancellationToken>())
            .Returns(call => RateLoadResult.Loaded(call.Arg<DateOnly>(), Rates(call.Arg<DateOnly>())));
        _viewModel = new MainViewModel(_rateService, _clock, new ConversionCalculator(), new AmountValidator(), _dialogs);
    }

    // US1 — convert at the official rate

    [Fact]
    public async Task Load_FillsCurrenciesWithMdlAndSelectsEurToMdl()
    {
        await _viewModel.LoadRatesAsync();

        Assert.Equal(["EUR", "HUF", "MDL", "USD"], _viewModel.Currencies.Select(c => c.Code));
        Assert.Equal("EUR", _viewModel.FromCurrency!.Code);
        Assert.Equal("MDL", _viewModel.ToCurrency!.Code);
        Assert.Equal("EUR — Euro", _viewModel.FromCurrency.Display);
        Assert.Empty(_viewModel.StatusText);
    }

    [Fact]
    public async Task Load_ShowsRateDateAndSource()
    {
        await _viewModel.LoadRatesAsync();

        Assert.Equal("Курс на 02.12.2026 · Источник: National Bank of Moldova (bnm.md)", _viewModel.RateInfoText);
    }

    [Fact]
    public async Task Convert_EurToMdl_ShowsResultAndBothUnitRates()
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.Amount = "100";

        _viewModel.ConvertCommand.Execute(null);

        Assert.Equal("100 EUR = 2 013,12 MDL", Normalize(_viewModel.ResultText));
        Assert.Equal("1 EUR = 20,1312 MDL · 1 MDL = 0,0497 EUR", Normalize(_viewModel.UnitRatesText));
        Assert.Empty(_viewModel.AmountError);
    }

    [Fact]
    public async Task SwapAndConvert_GivesReverseDirection()
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.Amount = "2013,12";

        _viewModel.SwapCommand.Execute(null);
        _viewModel.ConvertCommand.Execute(null);

        Assert.Equal("MDL", _viewModel.FromCurrency!.Code);
        Assert.Equal("EUR", _viewModel.ToCurrency!.Code);
        Assert.Equal("2 013,12 MDL = 100,00 EUR", Normalize(_viewModel.ResultText));
    }

    [Fact]
    public async Task Swap_ClearsPreviousResult()
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.Amount = "100";
        _viewModel.ConvertCommand.Execute(null);

        _viewModel.SwapCommand.Execute(null);

        Assert.Empty(_viewModel.ResultText);
    }

    [Fact]
    public async Task Convert_CrossRateWithNominal_UsesUnitRates()
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.FromCurrency = Option("HUF");
        _viewModel.ToCurrency = Option("EUR");
        _viewModel.Amount = "10000";

        _viewModel.ConvertCommand.Execute(null);

        // 10 000 HUF × 0,05465 MDL / 20,1312 MDL per EUR = 27,147…
        Assert.Equal("10 000 HUF = 27,15 EUR", Normalize(_viewModel.ResultText));
    }

    [Fact]
    public async Task Convert_SameCurrency_ReturnsAmountWithoutError()
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.ToCurrency = Option("EUR");
        _viewModel.Amount = "100";

        _viewModel.ConvertCommand.Execute(null);

        Assert.Equal("100 EUR = 100,00 EUR", Normalize(_viewModel.ResultText));
        Assert.Empty(_viewModel.AmountError);
        Assert.Empty(_viewModel.StatusText);
    }

    [Fact]
    public async Task Convert_ResultBelowOne_IsShownWithFourDecimals()
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.FromCurrency = Option("MDL");
        _viewModel.ToCurrency = Option("EUR");
        _viewModel.Amount = "1";

        _viewModel.ConvertCommand.Execute(null);

        Assert.Equal("1 MDL = 0,0497 EUR", Normalize(_viewModel.ResultText));
    }

    [Fact]
    public void ConvertButton_DisabledBeforeRatesAreLoaded()
    {
        _viewModel.Amount = "100";

        Assert.False(_viewModel.ConvertCommand.CanExecute(null));
    }

    [Fact]
    public async Task ConvertButton_DisabledUntilAmountIsEntered()
    {
        await _viewModel.LoadRatesAsync();

        Assert.False(_viewModel.ConvertCommand.CanExecute(null));
        _viewModel.Amount = "   ";
        Assert.False(_viewModel.ConvertCommand.CanExecute(null));
        _viewModel.Amount = "1";
        Assert.True(_viewModel.ConvertCommand.CanExecute(null));
    }

    [Fact]
    public async Task ConvertButton_DisabledWhenCurrencyNotChosen()
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.Amount = "1";

        _viewModel.ToCurrency = null;

        Assert.False(_viewModel.ConvertCommand.CanExecute(null));
    }

    [Fact]
    public async Task ConvertButton_DisabledWhileLoading()
    {
        var pending = new TaskCompletionSource<RateLoadResult>();
        await _viewModel.LoadRatesAsync();
        _viewModel.Amount = "1";
        _rateService.LoadAsync(Arg.Any<DateOnly>(), Arg.Any<CancellationToken>()).Returns(pending.Task);

        var loading = _viewModel.LoadRatesAsync();

        Assert.True(_viewModel.IsLoading);
        Assert.Equal("Загрузка курсов…", _viewModel.StatusText);
        Assert.False(_viewModel.ConvertCommand.CanExecute(null));
        Assert.False(_viewModel.RefreshCommand.CanExecute(null));

        pending.SetResult(RateLoadResult.Loaded(Today, Rates(Today)));
        await loading;

        Assert.False(_viewModel.IsLoading);
        Assert.True(_viewModel.ConvertCommand.CanExecute(null));
    }

    [Fact]
    public async Task Reload_KeepsChosenCurrencies()
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.FromCurrency = Option("USD");
        _viewModel.ToCurrency = Option("HUF");

        await _viewModel.LoadRatesAsync();

        Assert.Equal("USD", _viewModel.FromCurrency!.Code);
        Assert.Equal("HUF", _viewModel.ToCurrency!.Code);
    }

    // US4 — invalid input

    [Theory]
    [InlineData("-5", "Сумма должна быть больше нуля.")]
    [InlineData("0", "Сумма должна быть больше нуля.")]
    [InlineData("abc", "Сумма должна быть числом, например 100 или 12,5.")]
    [InlineData("1,2,3", "Сумма должна быть числом, например 100 или 12,5.")]
    [InlineData("1234567890123456", "Слишком большая сумма (не более 15 цифр в целой части).")]
    [InlineData("1,12345", "Не более 4 знаков после запятой.")]
    public async Task Convert_InvalidAmount_ShowsErrorAndNoResult(string amount, string message)
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.Amount = amount;

        _viewModel.ConvertCommand.Execute(null);

        Assert.Equal(message, _viewModel.AmountError);
        Assert.Empty(_viewModel.ResultText);
        Assert.Empty(_viewModel.UnitRatesText);
    }

    [Fact]
    public async Task Convert_InvalidAmountAfterValidOne_ClearsOldResult()
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.Amount = "100";
        _viewModel.ConvertCommand.Execute(null);

        _viewModel.Amount = "abc";
        _viewModel.ConvertCommand.Execute(null);

        Assert.Empty(_viewModel.ResultText);
        Assert.NotEmpty(_viewModel.AmountError);
    }

    [Fact]
    public async Task Convert_ValidAmountAfterError_ClearsError()
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.Amount = "0";
        _viewModel.ConvertCommand.Execute(null);

        _viewModel.Amount = "12.5";
        _viewModel.ConvertCommand.Execute(null);

        Assert.Empty(_viewModel.AmountError);
        Assert.NotEmpty(_viewModel.ResultText);
    }

    // US2 — chosen date, weekends and holidays

    [Fact]
    public void SelectedDate_DefaultsToTodayAndCannotBeInFuture()
    {
        Assert.Equal(Today.ToDateTime(TimeOnly.MinValue), _viewModel.SelectedDate);
        Assert.Equal(Today.ToDateTime(TimeOnly.MinValue), _viewModel.MaxDate);

        _viewModel.SelectedDate = new DateTime(2026, 12, 10);

        Assert.Equal(Today.ToDateTime(TimeOnly.MinValue), _viewModel.SelectedDate);
    }

    [Fact]
    public async Task SelectedDate_Change_LoadsRatesForThatDate()
    {
        _viewModel.SelectedDate = new DateTime(2026, 11, 20);

        await _rateService.Received(1).LoadAsync(new DateOnly(2026, 11, 20), Arg.Any<CancellationToken>());
        Assert.StartsWith("Курс на 20.11.2026", _viewModel.RateInfoText);
    }

    [Fact]
    public async Task Load_RatesOfOtherDate_ShowsNotice()
    {
        var sunday = new DateOnly(2026, 11, 29);
        _rateService.LoadAsync(sunday, Arg.Any<CancellationToken>()).Returns(RateLoadResult.Loaded(sunday, Rates(Friday)));

        _viewModel.SelectedDate = sunday.ToDateTime(TimeOnly.MinValue);
        await Task.Yield();

        Assert.Equal("На 29.11.2026 курс не опубликован, показан курс на 27.11.2026.", _viewModel.NoticeText);
        Assert.StartsWith("Курс на 27.11.2026", _viewModel.RateInfoText);
    }

    [Fact]
    public async Task Load_NotFound_ShowsMessageAndDisablesConversion()
    {
        await _viewModel.LoadRatesAsync();
        _viewModel.Amount = "1";
        _rateService.LoadAsync(Arg.Any<DateOnly>(), Arg.Any<CancellationToken>()).Returns(RateLoadResult.NotFound(Today));

        await _viewModel.LoadRatesAsync();

        Assert.Equal("Курсы на 02.12.2026 и 10 предыдущих дней не найдены.", _viewModel.StatusText);
        Assert.Empty(_viewModel.Currencies);
        Assert.Empty(_viewModel.RateInfoText);
        Assert.False(_viewModel.ConvertCommand.CanExecute(null));
    }

    [Fact]
    public async Task Refresh_ReloadsRates()
    {
        await _viewModel.RefreshCommand.ExecuteAsync();

        await _rateService.Received(1).LoadAsync(Today, Arg.Any<CancellationToken>());
    }

    // US3 — offline with the cached rate

    [Fact]
    public async Task SourceFailed_WithCacheAccepted_UsesCachedRatesAndSaysSo()
    {
        var cached = Rates(Friday).AsCached();
        _rateService.LoadAsync(Arg.Any<DateOnly>(), Arg.Any<CancellationToken>())
            .Returns(RateLoadResult.SourceFailed(Today, "нет связи с сервером bnm.md", cached));
        _dialogs.Confirm(Arg.Any<string>(), Arg.Any<string>()).Returns(true);

        await _viewModel.LoadRatesAsync();

        _dialogs.Received(1).Confirm(
            "Не удалось получить курсы: нет связи с сервером bnm.md\n\nИспользовать сохранённый курс на 27.11.2026?",
            "Конвертер валют");
        Assert.Equal("Курс на 27.11.2026 · Источник: National Bank of Moldova (bnm.md) · из кэша", _viewModel.RateInfoText);
        Assert.Equal("Нет связи с источником, используется сохранённый курс на 27.11.2026.", _viewModel.NoticeText);
        Assert.Empty(_viewModel.StatusText);

        _viewModel.Amount = "100";
        _viewModel.ConvertCommand.Execute(null);
        Assert.Equal("100 EUR = 2 013,12 MDL", Normalize(_viewModel.ResultText));
    }

    [Fact]
    public async Task SourceFailed_WithCacheDeclined_ShowsErrorAndDisablesConversion()
    {
        _rateService.LoadAsync(Arg.Any<DateOnly>(), Arg.Any<CancellationToken>())
            .Returns(RateLoadResult.SourceFailed(Today, "нет связи с сервером bnm.md", Rates(Friday).AsCached()));
        _dialogs.Confirm(Arg.Any<string>(), Arg.Any<string>()).Returns(false);
        _viewModel.Amount = "100";

        await _viewModel.LoadRatesAsync();

        Assert.Equal(
            "Не удалось получить курсы: нет связи с сервером bnm.md. Проверьте подключение и нажмите «Обновить курсы».",
            _viewModel.StatusText);
        Assert.False(_viewModel.ConvertCommand.CanExecute(null));
        Assert.True(_viewModel.RefreshCommand.CanExecute(null));
    }

    [Fact]
    public async Task SourceFailed_WithoutCache_ShowsErrorWithoutDialog()
    {
        _rateService.LoadAsync(Arg.Any<DateOnly>(), Arg.Any<CancellationToken>())
            .Returns(RateLoadResult.SourceFailed(Today, "нет связи с сервером bnm.md", null));

        await _viewModel.LoadRatesAsync();

        _dialogs.DidNotReceiveWithAnyArgs().Confirm(default!, default!);
        Assert.StartsWith("Не удалось получить курсы: нет связи с сервером bnm.md.", _viewModel.StatusText);
        Assert.Empty(_viewModel.Currencies);
    }

    [Fact]
    public async Task Loaded_CacheSaveFailed_ShowsNoticeButUsesRates()
    {
        _rateService.LoadAsync(Arg.Any<DateOnly>(), Arg.Any<CancellationToken>())
            .Returns(RateLoadResult.Loaded(Today, Rates(Today), "файл занят"));

        await _viewModel.LoadRatesAsync();

        Assert.Equal("Курсы загружены, но не сохранены в кэш: файл занят", _viewModel.NoticeText);
        Assert.NotEmpty(_viewModel.Currencies);
    }

    [Fact]
    public async Task Load_UnexpectedException_IsShownInsteadOfCrashing()
    {
        _rateService.LoadAsync(Arg.Any<DateOnly>(), Arg.Any<CancellationToken>()).ThrowsAsync(new InvalidOperationException("сбой"));

        await _viewModel.LoadRatesAsync();

        Assert.Equal("Непредвиденная ошибка: сбой", _viewModel.StatusText);
        Assert.False(_viewModel.IsLoading);
    }

    private CurrencyOption Option(string code) => _viewModel.Currencies.Single(c => c.Code == code);

    // ru-RU uses a no-break space as group separator.
    private static string Normalize(string text) => text.Replace(' ', ' ').Replace(' ', ' ');

    private static RateSet Rates(DateOnly date) => RateSet.Create(
        date,
        RateSet.BnmSourceName,
        [
            new Currency("EUR", "Euro", 1, 20.1312m),
            new Currency("USD", "US Dollar", 1, 18.3536m),
            new Currency("HUF", "Hungarian Forint", 100, 5.4650m),
        ],
        new DateTimeOffset(2026, 12, 2, 10, 0, 0, TimeSpan.FromHours(2)));
}
