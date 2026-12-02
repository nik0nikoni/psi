using System.Net.Http;
using System.Windows;
using System.Windows.Threading;
using CurrencyConverter.Core.Conversion;
using CurrencyConverter.Core.Services;
using CurrencyConverter.Core.Validation;
using CurrencyConverter.Infrastructure.Bnm;
using CurrencyConverter.Infrastructure.Caching;
using CurrencyConverter.Infrastructure.Configuration;
using CurrencyConverter.Infrastructure.Time;
using CurrencyConverter.Presentation.Abstractions;
using CurrencyConverter.Presentation.ViewModels;
using CurrencyConverter.Wpf.Services;
using CurrencyConverter.Wpf.Views;

namespace CurrencyConverter.Wpf;

public partial class App : Application
{
    private static readonly TimeSpan RequestTimeout = TimeSpan.FromSeconds(10);

    private readonly IUserDialogs _dialogs = new MessageBoxDialogs();
    private HttpClient? _httpClient;

    // Composition root: dependencies are wired here by hand instead of StartupUri.
    protected override async void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);
        DispatcherUnhandledException += OnDispatcherUnhandledException;

        var options = AppOptions.Parse(e.Args, AppOptions.DefaultDataFolder);
        var clock = new SystemClock();
        _httpClient = new HttpClient { Timeout = RequestTimeout };

        var source = new BnmRateSource(_httpClient, options.SourceUrl, new BnmXmlParser(), clock);
        var rateService = new RateService(source, new JsonRateCache(options.CacheFile));
        var viewModel = new MainViewModel(rateService, clock, new ConversionCalculator(), new AmountValidator(), _dialogs);

        var mainWindow = new MainWindow { DataContext = viewModel };
        MainWindow = mainWindow;
        mainWindow.Show();

        await viewModel.LoadRatesAsync();
    }

    protected override void OnExit(ExitEventArgs e)
    {
        _httpClient?.Dispose();
        base.OnExit(e);
    }

    // Last line of defence: an unexpected error is reported instead of crashing the application.
    private void OnDispatcherUnhandledException(object sender, DispatcherUnhandledExceptionEventArgs e)
    {
        _dialogs.ShowError(Texts.Unexpected(e.Exception.Message), Texts.ErrorTitle);
        e.Handled = true;
    }
}
