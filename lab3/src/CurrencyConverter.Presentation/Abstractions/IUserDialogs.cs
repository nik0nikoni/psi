namespace CurrencyConverter.Presentation.Abstractions;

public interface IUserDialogs
{
    bool Confirm(string message, string title);

    void ShowError(string message, string title);
}
