using System.Windows;
using CurrencyConverter.Presentation.Abstractions;

namespace CurrencyConverter.Wpf.Services;

public sealed class MessageBoxDialogs : IUserDialogs
{
    public bool Confirm(string message, string title) =>
        MessageBox.Show(message, title, MessageBoxButton.YesNo, MessageBoxImage.Warning) == MessageBoxResult.Yes;

    public void ShowError(string message, string title) =>
        MessageBox.Show(message, title, MessageBoxButton.OK, MessageBoxImage.Error);
}
