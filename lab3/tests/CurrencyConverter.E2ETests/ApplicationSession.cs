using System.Diagnostics;
using FlaUI.Core;
using FlaUI.Core.AutomationElements;
using FlaUI.Core.Tools;
using FlaUI.UIA3;

namespace CurrencyConverter.E2ETests;

// Starts the real WPF application with --source-url and --data and drives it through UI Automation.
public sealed class ApplicationSession : IDisposable
{
    public static readonly TimeSpan Timeout = TimeSpan.FromSeconds(20);

    private readonly Application _application;
    private readonly UIA3Automation _automation = new();

    private ApplicationSession(string sourceUrl, string dataDirectory)
    {
        var startInfo = new ProcessStartInfo(Path.Combine(AppContext.BaseDirectory, "CurrencyConverter.Wpf.exe"))
        {
            WorkingDirectory = dataDirectory,
        };
        startInfo.ArgumentList.Add("--source-url");
        startInfo.ArgumentList.Add(sourceUrl);
        startInfo.ArgumentList.Add("--data");
        startInfo.ArgumentList.Add(dataDirectory);

        _application = Application.Launch(startInfo);
    }

    public bool HasExited => _application.HasExited;

    public static ApplicationSession Start(string sourceUrl, string dataDirectory) => new(sourceUrl, dataDirectory);

    public MainWindowDriver GetMainWindow()
    {
        var window = _application.GetMainWindow(_automation, Timeout)
            ?? throw new InvalidOperationException("The main window did not appear.");

        return new MainWindowDriver(window);
    }

    public void Dispose()
    {
        if (!_application.HasExited)
        {
            _application.Close();
            if (!Retry.WhileFalse(() => _application.HasExited, TimeSpan.FromSeconds(5)).Result)
            {
                _application.Kill();
            }
        }

        _application.Dispose();
        _automation.Dispose();
    }
}

public sealed class MainWindowDriver
{
    // IDYES: the automation id of the "Yes" button of a standard Windows message box.
    private const string MessageBoxYesButtonId = "6";
    private const string MessageBoxNoButtonId = "7";

    private readonly Window _window;

    public MainWindowDriver(Window window)
    {
        _window = window;
    }

    public TextBox AmountBox => FindById("AmountBox").AsTextBox();

    public Button ConvertButton => FindById("ConvertButton").AsButton();

    public Button SwapButton => FindById("SwapButton").AsButton();

    public string ResultText => Text("ResultText");

    public string UnitRatesText => Text("UnitRatesText");

    public string AmountError => Text("AmountError");

    public string RateInfoText => Text("RateInfoText");

    public string NoticeText => Text("NoticeText");

    public string StatusText => Text("StatusText");

    public string FromCurrency => FindById("FromCurrency").AsComboBox().SelectedItem?.Text ?? string.Empty;

    public string ToCurrency => FindById("ToCurrency").AsComboBox().SelectedItem?.Text ?? string.Empty;

    public void WaitUntilRatesLoaded() =>
        Retry.WhileTrue(() => RateInfoText.Length == 0, ApplicationSession.Timeout, throwOnTimeout: true);

    public void WaitUntilStatus(Func<string, bool> predicate) =>
        Retry.WhileFalse(() => predicate(StatusText), ApplicationSession.Timeout, throwOnTimeout: true);

    public void EnterAmount(string amount) => AmountBox.Text = amount;

    // Types a date into the DatePicker text field and commits it with Enter, as a user would.
    public void TypeRateDate(string date)
    {
        var picker = FindById("RateDate");
        var textBox = picker.FindFirstDescendant(condition => condition.ByControlType(FlaUI.Core.Definitions.ControlType.Edit))
            ?? throw new InvalidOperationException("The date picker has no text field.");
        textBox.Focus();
        textBox.AsTextBox().Text = date;
        FlaUI.Core.Input.Keyboard.Type(FlaUI.Core.WindowsAPI.VirtualKeyShort.ENTER);
    }

    public string RateDateText =>
        FindById("RateDate").FindFirstDescendant(condition => condition.ByControlType(FlaUI.Core.Definitions.ControlType.Edit))?.AsTextBox().Text ?? string.Empty;

    public void Convert() => ConvertButton.Invoke();

    public Window WaitForMessageBox() =>
        Retry.WhileNull(() => _window.ModalWindows.FirstOrDefault(), ApplicationSession.Timeout, throwOnTimeout: true).Result!;

    public void AnswerMessageBox(bool yes)
    {
        var buttonId = yes ? MessageBoxYesButtonId : MessageBoxNoButtonId;
        var dialog = WaitForMessageBox();
        var button = dialog.FindFirstDescendant(condition => condition.ByAutomationId(buttonId))
            ?? throw new InvalidOperationException("The message box has no Yes/No buttons.");
        button.AsButton().Invoke();
    }

    private string Text(string automationId) => Normalize(FindById(automationId).Name);

    private AutomationElement FindById(string automationId) =>
        _window.FindFirstDescendant(condition => condition.ByAutomationId(automationId))
        ?? throw new InvalidOperationException($"Element '{automationId}' was not found.");

    // ru-RU number formatting uses no-break spaces between digit groups.
    private static string Normalize(string text) => text.Replace(' ', ' ').Replace(' ', ' ');
}
