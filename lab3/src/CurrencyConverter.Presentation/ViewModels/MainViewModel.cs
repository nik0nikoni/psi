using System.Collections.ObjectModel;
using System.Globalization;
using CurrencyConverter.Core.Abstractions;
using CurrencyConverter.Core.Conversion;
using CurrencyConverter.Core.Models;
using CurrencyConverter.Presentation.Mvvm;

namespace CurrencyConverter.Presentation.ViewModels;

public sealed class MainViewModel : ObservableObject
{
    private const string DefaultFromCode = "EUR";
    private const string DefaultToCode = "MDL";

    private readonly IRateService _rateService;
    private readonly IClock _clock;
    private readonly ConversionCalculator _calculator;

    private RateSet? _rates;
    private string _amount = string.Empty;
    private CurrencyOption? _fromCurrency;
    private CurrencyOption? _toCurrency;
    private bool _isLoading;
    private string _resultText = string.Empty;
    private string _unitRatesText = string.Empty;
    private string _amountError = string.Empty;
    private string _rateInfoText = string.Empty;
    private string _noticeText = string.Empty;
    private string _statusText = string.Empty;

    public MainViewModel(IRateService rateService, IClock clock, ConversionCalculator calculator)
    {
        _rateService = rateService;
        _clock = clock;
        _calculator = calculator;

        ConvertCommand = new RelayCommand(Convert, () => CanConvert);
        SwapCommand = new RelayCommand(Swap, () => FromCurrency is not null && ToCurrency is not null);
        RefreshCommand = new AsyncRelayCommand(LoadRatesAsync, () => !IsLoading);
    }

    public ObservableCollection<CurrencyOption> Currencies { get; } = [];

    public RelayCommand ConvertCommand { get; }

    public RelayCommand SwapCommand { get; }

    public AsyncRelayCommand RefreshCommand { get; }

    public string Amount
    {
        get => _amount;
        set
        {
            if (SetProperty(ref _amount, value ?? string.Empty))
            {
                ConvertCommand.RaiseCanExecuteChanged();
            }
        }
    }

    public CurrencyOption? FromCurrency
    {
        get => _fromCurrency;
        set
        {
            if (SetProperty(ref _fromCurrency, value))
            {
                RaiseCommandStates();
            }
        }
    }

    public CurrencyOption? ToCurrency
    {
        get => _toCurrency;
        set
        {
            if (SetProperty(ref _toCurrency, value))
            {
                RaiseCommandStates();
            }
        }
    }

    public bool IsLoading
    {
        get => _isLoading;
        private set
        {
            if (SetProperty(ref _isLoading, value))
            {
                RaiseCommandStates();
            }
        }
    }

    public bool CanConvert =>
        !IsLoading && _rates is not null && !string.IsNullOrWhiteSpace(Amount) && FromCurrency is not null && ToCurrency is not null;

    public string ResultText
    {
        get => _resultText;
        private set => SetProperty(ref _resultText, value);
    }

    public string UnitRatesText
    {
        get => _unitRatesText;
        private set => SetProperty(ref _unitRatesText, value);
    }

    public string AmountError
    {
        get => _amountError;
        private set => SetProperty(ref _amountError, value);
    }

    public string RateInfoText
    {
        get => _rateInfoText;
        private set => SetProperty(ref _rateInfoText, value);
    }

    public string NoticeText
    {
        get => _noticeText;
        private set => SetProperty(ref _noticeText, value);
    }

    public string StatusText
    {
        get => _statusText;
        private set => SetProperty(ref _statusText, value);
    }

    public async Task LoadRatesAsync()
    {
        var requestedDate = _clock.Today;
        IsLoading = true;
        StatusText = Texts.Loading;
        NoticeText = string.Empty;

        try
        {
            var result = await _rateService.LoadAsync(requestedDate);
            ApplyLoadResult(result);
        }
        catch (Exception exception)
        {
            StatusText = Texts.Unexpected(exception.Message);
        }
        finally
        {
            IsLoading = false;
        }
    }

    private void ApplyLoadResult(RateLoadResult result)
    {
        switch (result.Status)
        {
            case RateLoadStatus.Loaded:
                UseRates(result.Rates!);
                StatusText = string.Empty;
                break;
            case RateLoadStatus.NotFound:
                StatusText = Texts.NotFound(result.RequestedDate);
                break;
            default:
                StatusText = Texts.SourceFailed(result.ErrorMessage ?? string.Empty);
                break;
        }
    }

    private void UseRates(RateSet rates)
    {
        var fromCode = FromCurrency?.Code ?? DefaultFromCode;
        var toCode = ToCurrency?.Code ?? DefaultToCode;

        _rates = rates;
        Currencies.Clear();
        foreach (var currency in rates.Currencies)
        {
            Currencies.Add(new CurrencyOption(currency));
        }

        FromCurrency = FindOption(fromCode) ?? Currencies.FirstOrDefault();
        ToCurrency = FindOption(toCode) ?? Currencies.FirstOrDefault();
        RateInfoText = Texts.RateInfo(rates);
        ClearResult();
        RaiseCommandStates();
    }

    private CurrencyOption? FindOption(string code) =>
        Currencies.FirstOrDefault(option => option.Code == code);

    private void Convert()
    {
        if (!CanConvert)
        {
            return;
        }

        var normalized = Amount.Trim().Replace(',', '.');
        if (!decimal.TryParse(normalized, NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out var amount) || amount <= 0)
        {
            ClearResult();
            AmountError = "Введите положительное число.";
            return;
        }

        var result = _calculator.Convert(amount, FromCurrency!.Currency, ToCurrency!.Currency);
        AmountError = string.Empty;
        ResultText = Texts.Result(result);
        UnitRatesText = Texts.UnitRates(result);
    }

    private void Swap()
    {
        (FromCurrency, ToCurrency) = (ToCurrency, FromCurrency);
        ClearResult();
    }

    private void ClearResult()
    {
        ResultText = string.Empty;
        UnitRatesText = string.Empty;
    }

    private void RaiseCommandStates()
    {
        OnPropertyChanged(nameof(CanConvert));
        ConvertCommand.RaiseCanExecuteChanged();
        SwapCommand.RaiseCanExecuteChanged();
        RefreshCommand.RaiseCanExecuteChanged();
    }
}
