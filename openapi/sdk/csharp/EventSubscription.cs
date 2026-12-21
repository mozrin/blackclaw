using System.Buffers;
using System.Net.WebSockets;
using System.Text;
using System.Text.Json;

namespace Blackclaw.Census;

/// <summary>Prepare and consume a PlanetSide 2 event subscription.</summary>
public sealed class EventSubscription
{
    public Uri Url { get; }
    public string Message { get; }

    public EventSubscription(string serviceId, string environment = "ps2",
        IReadOnlyList<string>? characters = null, IReadOnlyList<string>? worlds = null,
        IReadOnlyList<string>? eventNames = null, bool matchBoth = false)
    {
        if ((characters?.Count ?? 0) == 0 && (worlds?.Count ?? 0) == 0)
        {
            throw new ArgumentException("Select a character or world for the Census subscription.");
        }
        var environmentValue = Uri.EscapeDataString(environment);
        var serviceValue = Uri.EscapeDataString("s:" + serviceId);
        Url = new Uri($"@CENSUS_EVENT_ENDPOINT@?environment={environmentValue}&service-id={serviceValue}");
        Message = JsonSerializer.Serialize(new
        {
            service = "@CENSUS_EVENT_SERVICE@",
            action = "@CENSUS_EVENT_ACTION@",
            characters = characters ?? [],
            worlds = worlds ?? [],
            eventNames = eventNames ?? ["all"],
            logicalAndCharactersWithWorlds = matchBoth,
        });
    }

    public async Task<ClientWebSocket> ConnectAsync(CancellationToken cancellationToken = default)
    {
        var socket = new ClientWebSocket();
        try
        {
            await socket.ConnectAsync(Url, cancellationToken).ConfigureAwait(false);
            await socket.SendAsync(Encoding.UTF8.GetBytes(Message), WebSocketMessageType.Text,
                endOfMessage: true, cancellationToken).ConfigureAwait(false);
            return socket;
        }
        catch
        {
            socket.Dispose();
            throw;
        }
    }

    public static async Task<JsonElement?> ReceiveAsync(WebSocket socket, CancellationToken cancellationToken = default)
    {
        var frame = new ArrayBufferWriter<byte>();
        ValueWebSocketReceiveResult result;
        do
        {
            result = await socket.ReceiveAsync(frame.GetMemory(4096), cancellationToken).ConfigureAwait(false);
            if (result.MessageType == WebSocketMessageType.Close)
            {
                return null;
            }
            frame.Advance(result.Count);
        } while (!result.EndOfMessage);
        return Decode(frame.WrittenMemory);
    }

    public static JsonElement Decode(ReadOnlyMemory<byte> frame)
    {
        using var document = JsonDocument.Parse(frame);
        if (document.RootElement.ValueKind != JsonValueKind.Object)
        {
            throw new JsonException("A Census event frame must be a JSON object.");
        }
        return document.RootElement.Clone();
    }
}
