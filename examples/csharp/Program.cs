using Blackclaw.Census;

var serviceId = Environment.GetEnvironmentVariable("CENSUS_SERVICE_ID") ?? "example";
var basePath = Environment.GetEnvironmentVariable("CENSUS_BASE_URL");
var baseUrl = basePath is null ? null : new Uri(basePath);
var census = new CensusClient(serviceId, baseUrl: baseUrl);
const string ns = "ps2:v2";
var inventory = await census.DiscoverAsync(ns);
var collection = inventory.GetProperty("datatype_list").EnumerateArray()
    .Select(entry => entry.GetProperty("name").GetString())
    .First(name => name == "faction")!;
var document = await census.QueryAsync(ns, collection, [new("faction_id", "1"), new("c:limit", "1")]);
Console.WriteLine(document.GetProperty(collection + "_list")[0].GetProperty("name").GetProperty("en").GetString());

var eq2 = new Eq2Client(serviceId, baseUrl: baseUrl);
var character = await eq2.CharacterAsync(Environment.GetEnvironmentVariable("CENSUS_CHARACTER_ID") ?? "450971707027");
if (character is not null)
{
    var world = character.Raw.TryGetProperty("locationdata", out var location) && location.TryGetProperty("world", out var value)
        ? value.GetString() : null;
    Console.WriteLine($"{character.Id} {character.Name} {character.Level} {world}");
}
