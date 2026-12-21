Imports Blackclaw.Census
Imports System.Text.Json
Imports System.Threading.Tasks

Module Program
    Sub Main()
        RunAsync().GetAwaiter().GetResult()
    End Sub

    Private Async Function RunAsync() As Task
        Dim serviceId = If(Environment.GetEnvironmentVariable("CENSUS_SERVICE_ID"), "example")
        Dim basePath = Environment.GetEnvironmentVariable("CENSUS_BASE_URL")
        Dim baseUrl = If(basePath Is Nothing, Nothing, New Uri(basePath))
        Dim census As New CensusClient(serviceId, baseUrl:=baseUrl)
        Const ns As String = "ps2:v2"
        Dim inventory = Await census.DiscoverAsync(ns)
        Dim collection = inventory.GetProperty("datatype_list").EnumerateArray() _
            .Select(Function(entry) entry.GetProperty("name").GetString()) _
            .First(Function(name) name = "faction")
        Dim filters As New Dictionary(Of String, String) From {{"faction_id", "1"}, {"c:limit", "1"}}
        Dim document = Await census.QueryAsync(ns, collection, filters)
        Console.WriteLine(document.GetProperty(collection & "_list")(0).GetProperty("name").GetProperty("en").GetString())

        Dim eq2 As New Eq2Client(serviceId, baseUrl:=baseUrl)
        Dim character = Await eq2.CharacterAsync(If(Environment.GetEnvironmentVariable("CENSUS_CHARACTER_ID"), "450971707027"))
        If character IsNot Nothing Then
            Dim location As JsonElement
            Dim world As JsonElement
            Dim worldName = If(character.Raw.TryGetProperty("locationdata", location) AndAlso location.TryGetProperty("world", world),
                               world.GetString(), "")
            Console.WriteLine($"{character.Id} {character.Name} {character.Level} {worldName}")
        End If
    End Function
End Module
