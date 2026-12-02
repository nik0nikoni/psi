using System.Windows;
using System.Windows.Controls;
using System.Windows.Data;

namespace CurrencyConverter.Wpf.Views;

public partial class MainWindow : Window
{
    public MainWindow()
    {
        InitializeComponent();
    }

    // The view model replaces a future date with today, but DatePicker keeps the text the user typed;
    // once the binding has finished, the text is rebuilt from the corrected date in the culture DatePicker parses with.
    private void OnRateDateSourceUpdated(object? sender, DataTransferEventArgs e)
    {
        if (sender is DatePicker picker)
        {
            Dispatcher.BeginInvoke(() => picker.Text = picker.SelectedDate?.ToShortDateString());
        }
    }
}
