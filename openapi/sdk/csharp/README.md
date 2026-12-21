# Blackclaw for .NET

The `Blackclaw.Census` package targets .NET 10 and supports C# and VB.NET from
the same assembly. The client uses `HttpClient` and returns immutable
`JsonElement` snapshots for public collection queries. Typed lookups use string
identifiers. Use `GetRawText()` on a numeric JSON value to read its exact
representation without converting it to floating point.

```sh
dotnet pack packages/csharp/Blackclaw.Census.csproj
dotnet run --project examples/csharp/Example.csproj
dotnet run --project examples/vbnet/Example.vbproj
```

Provide your own `HttpClient` when the consuming application manages its HTTP
configuration. Set `CENSUS_SERVICE_ID` to a registered ID for normal Census use.
