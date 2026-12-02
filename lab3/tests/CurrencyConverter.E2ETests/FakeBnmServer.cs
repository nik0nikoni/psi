using System.Net;
using System.Net.Sockets;
using System.Text;

namespace CurrencyConverter.E2ETests;

// Local stand-in for www.bnm.md: answers official_exchange_rates requests with a real BNM response
// relabelled with the requested date, or 404 for the dates listed in MissingDates.
public sealed class FakeBnmServer : IDisposable
{
    private static readonly string Sample =
        File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "TestData", "bnm-2026-12-02.xml"));

    private readonly HttpListener _listener = new();
    private readonly Task _loop;
    private readonly List<string> _requestedDates = [];

    public FakeBnmServer(int missingFirstRequests = 0)
    {
        MissingFirstRequests = missingFirstRequests;
        BaseUrl = $"http://localhost:{GetFreePort()}/";
        _listener.Prefixes.Add(BaseUrl);
        _listener.Start();
        _loop = Task.Run(ServeAsync);
    }

    public string BaseUrl { get; }

    // The first N requests get 404, like a date without published rates.
    public int MissingFirstRequests { get; }

    public IReadOnlyList<string> RequestedDates
    {
        get
        {
            lock (_requestedDates)
            {
                return _requestedDates.ToList();
            }
        }
    }

    public static int GetFreePort()
    {
        using var probe = new TcpListener(IPAddress.Loopback, 0);
        probe.Start();
        return ((IPEndPoint)probe.LocalEndpoint).Port;
    }

    public void Dispose()
    {
        _listener.Stop();
        _listener.Close();
        try
        {
            _loop.Wait(TimeSpan.FromSeconds(2));
        }
        catch (AggregateException)
        {
            // The loop ends with an exception when the listener is stopped.
        }
    }

    private async Task ServeAsync()
    {
        while (_listener.IsListening)
        {
            HttpListenerContext context;
            try
            {
                context = await _listener.GetContextAsync();
            }
            catch (Exception exception) when (exception is HttpListenerException or ObjectDisposedException or InvalidOperationException)
            {
                return;
            }

            var date = context.Request.QueryString["date"] ?? string.Empty;
            int requestNumber;
            lock (_requestedDates)
            {
                _requestedDates.Add(date);
                requestNumber = _requestedDates.Count;
            }

            if (requestNumber <= MissingFirstRequests)
            {
                context.Response.StatusCode = 404;
                context.Response.Close();
                continue;
            }

            var body = Encoding.UTF8.GetBytes(Sample.Replace("Date=\"02.12.2026\"", $"Date=\"{date}\""));
            context.Response.ContentType = "text/xml; charset=UTF-8";
            context.Response.ContentLength64 = body.Length;
            await context.Response.OutputStream.WriteAsync(body);
            context.Response.Close();
        }
    }
}
