using System.Globalization;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace Blackclaw.Census;

public sealed class CensusError(JsonElement document) : Exception(
    CensusClient.Text(CensusClient.Field(document, "errorMessage"))
    ?? CensusClient.Text(CensusClient.Field(document, "error"))
    ?? "Census reported an error")
{
    public JsonElement Document { get; } = document;
}

public sealed record Character(string Id, string? Name, int? Level, JsonElement Raw);
public sealed record Tournament(string Id, string? Description, JsonElement Raw);

/// <summary>Read-only access to any namespace and collection accepted by Census.</summary>
public sealed class CensusClient
{
    private static readonly HttpClient DefaultHttp = new() { Timeout = TimeSpan.FromSeconds(15) };
    private readonly string serviceId;
    private readonly HttpClient http;
    private readonly string baseUrl;

    public CensusClient(string serviceId, HttpClient? http = null, Uri? baseUrl = null)
    {
        ArgumentException.ThrowIfNullOrEmpty(serviceId);
        this.serviceId = serviceId;
        this.http = http ?? DefaultHttp;
        this.baseUrl = (baseUrl ?? new Uri("https://census.daybreakgames.com")).AbsoluteUri.TrimEnd('/');
    }

    public Task<JsonElement> DiscoverAsync(string ns, CancellationToken cancellationToken = default) =>
        ReadAsync(CensusRoutes.DiscoverCollections, [serviceId, ns], null, cancellationToken);

    public Task<JsonElement> QueryAsync(string ns, string collection,
        IEnumerable<KeyValuePair<string, string>>? query = null, CancellationToken cancellationToken = default) =>
        ReadAsync(CensusRoutes.QueryCollection, [serviceId, ns, collection], query, cancellationToken);

    public Task<JsonElement> LookupAsync(string ns, string collection, string id,
        IEnumerable<KeyValuePair<string, string>>? query = null, CancellationToken cancellationToken = default) =>
        ReadAsync(CensusRoutes.LookupRecord, [serviceId, ns, collection, id], query, cancellationToken);

    public async Task<long?> CountAsync(string ns, string collection,
        IEnumerable<KeyValuePair<string, string>>? query = null, CancellationToken cancellationToken = default)
    {
        var response = await ReadAsync(CensusRoutes.CountCollection, [serviceId, ns, collection], query, cancellationToken)
            .ConfigureAwait(false);
        var value = Field(response, "count");
        if (value.ValueKind != JsonValueKind.Number || !value.TryGetInt64(out var count))
        {
            throw new JsonException("Invalid Census count.");
        }
        return count < 0 ? null : count;
    }

    public async Task<Character?> CharacterAsync(string ns, string id, CancellationToken cancellationToken = default)
    {
        var eq2 = ns == CensusNamespaces.Eq2;
        var result = eq2
            ? await LookupAsync(ns, "character", id, cancellationToken: cancellationToken).ConfigureAwait(false)
            : await QueryAsync(ns, "character", [new("character_id", id), new("c:limit", "1")], cancellationToken).ConfigureAwait(false);
        var raw = First(result, "character_list");
        if (raw is null)
        {
            return null;
        }
        var record = raw.Value;
        var name = Field(record, "name");
        var level = ns.Split(':', 2)[0] switch
        {
            "eq2" => Field(Field(record, "type"), "level"),
            "ps2" or "ps2ps4us" or "ps2ps4eu" => Field(Field(record, "battle_rank"), "value"),
            _ => Field(record, "level"),
        };
        return new Character(
            Text(Field(record, eq2 ? "id" : "character_id")) ?? id,
            Text(name) ?? Text(Field(name, "first")),
            int.TryParse(Text(level), NumberStyles.Integer, CultureInfo.InvariantCulture, out var rank) ? rank : null,
            record);
    }

    public async Task<Tournament?> TournamentAsync(string id, CancellationToken cancellationToken = default)
    {
        var reply = await QueryAsync(CensusNamespaces.Mtgo, "tournament_calendar",
            [new("tournamentid", id), new("c:limit", "1")], cancellationToken).ConfigureAwait(false);
        var raw = First(reply, "tournament_calendar_list");
        return raw is JsonElement record
            ? new Tournament(Text(Field(record, "tournamentid")) ?? id, Text(Field(record, "description")), record)
            : null;
    }

    public Task<string> DiscoverXmlAsync(string ns, CancellationToken cancellationToken = default) =>
        http.GetStringAsync(Address(CensusRoutes.DiscoverCollectionsXml, [serviceId, ns], null), cancellationToken);

    public Task<string> CollectionXmlAsync(string ns, string collection, bool count = false,
        IEnumerable<KeyValuePair<string, string>>? query = null, CancellationToken cancellationToken = default) =>
        http.GetStringAsync(Address(CensusRoutes.ReadCollectionXml, [serviceId, count ? "count" : "get", ns, collection], query), cancellationToken);

    public Task<string> LookupXmlAsync(string ns, string collection, string id,
        IEnumerable<KeyValuePair<string, string>>? query = null, CancellationToken cancellationToken = default) =>
        http.GetStringAsync(Address(CensusRoutes.LookupRecordXml, [serviceId, ns, collection, id], query), cancellationToken);

    public Task<byte[]> ImageAsync(string product, string imageDirectory, string filename, CancellationToken cancellationToken = default) =>
        http.GetByteArrayAsync(Address(CensusRoutes.GetImageFile, [product, imageDirectory, filename], null), cancellationToken);

    private async Task<JsonElement> ReadAsync(string route, string[] parameters,
        IEnumerable<KeyValuePair<string, string>>? query, CancellationToken cancellationToken)
    {
        using var stream = await http.GetStreamAsync(Address(route, parameters, query), cancellationToken).ConfigureAwait(false);
        using var document = await JsonDocument.ParseAsync(stream, cancellationToken: cancellationToken).ConfigureAwait(false);
        var root = document.RootElement;
        if (root.ValueKind != JsonValueKind.Object)
        {
            throw new JsonException("Census returned a JSON value instead of an object.");
        }
        if (new[] { "error", "errorCode", "errorMessage" }.Any(key =>
            Field(root, key).ValueKind is not (JsonValueKind.Null or JsonValueKind.Undefined)))
        {
            throw new CensusError(root.Clone());
        }
        return root.Clone();
    }

    private string Address(string route, string[] parameters, IEnumerable<KeyValuePair<string, string>>? query)
    {
        var index = 0;
        var path = Regex.Replace(route, "\\{[^{}]+\\}", _ => EncodeSegment(parameters[index++]));
        var encoded = query is null ? "" : string.Join("&", query.Select(pair =>
            Uri.EscapeDataString(pair.Key) + "=" + Uri.EscapeDataString(pair.Value)));
        return baseUrl + path + (encoded.Length == 0 ? "" : "?" + encoded);
    }

    private static string EncodeSegment(string value)
    {
        ArgumentException.ThrowIfNullOrEmpty(value);
        if (value is "." or "..")
        {
            throw new ArgumentException("Invalid Census path segment.", nameof(value));
        }
        return Uri.EscapeDataString(value);
    }

    internal static JsonElement Field(JsonElement document, string key) =>
        document.ValueKind == JsonValueKind.Object && document.TryGetProperty(key, out var value) ? value : default;

    internal static string? Text(JsonElement value) => value.ValueKind switch
    {
        JsonValueKind.String => value.GetString(),
        JsonValueKind.Number => value.GetRawText(),
        _ => null,
    };

    private static JsonElement? First(JsonElement document, string key)
    {
        var rows = Field(document, key);
        if (rows.ValueKind != JsonValueKind.Array)
        {
            throw new JsonException($"Census returned an invalid {key}.");
        }
        return rows.GetArrayLength() == 0 ? null : rows[0];
    }
}

public sealed class Eq2Client(string serviceId, HttpClient? http = null, Uri? baseUrl = null)
{
    private readonly CensusClient census = new(serviceId, http, baseUrl);

    public Task<Character?> CharacterAsync(string id, CancellationToken cancellationToken = default) =>
        census.CharacterAsync(CensusNamespaces.Eq2, id, cancellationToken);
}
