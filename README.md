<h1 align="left"><img src="assets/wordmark.png" width="420" alt="Blackclaw"></h1>

Blackclaw provides read-only SDKs built from a shared OpenAPI contract for the
public Daybreak Census API. Your application talks directly to Census.
Blackclaw is community-maintained and unaffiliated with Daybreak Game Company
or Darkpaw Games.

The [Godot Census browser](app/README.md) is a standalone read-only tool and
an extended example of the GDScript SDK.

| SDK | Package | Runnable example | Reference |
| --- | --- | --- | --- |
| Dart Dio | [Dart](packages/dart-dio/) | [Example](examples/dart-dio/) | [Dart reference](https://github.com/mozrin/blackclaw/wiki/SDK-dart-dio) |
| TypeScript Axios | [TypeScript](packages/typescript-axios/) | [Example](examples/typescript-axios/) | [TypeScript reference](https://github.com/mozrin/blackclaw/wiki/SDK-typescript-axios) |
| Python | [Python](packages/python/) | [Example](examples/python/) | [Python reference](https://github.com/mozrin/blackclaw/wiki/SDK-python) |
| Rust | [Rust](packages/rust/) | [Example](examples/rust/) | [Rust reference](https://github.com/mozrin/blackclaw/wiki/SDK-rust) |
| Go | [Go](packages/go/) | [Example](examples/go/) | [Go reference](https://github.com/mozrin/blackclaw/wiki/SDK-go) |
| Kotlin | [Kotlin](packages/kotlin/) | [Example](examples/kotlin/) | [Kotlin reference](https://github.com/mozrin/blackclaw/wiki/SDK-kotlin) |
| Swift | [Swift](packages/swift/) | [Example](examples/swift/) | [Swift reference](https://github.com/mozrin/blackclaw/wiki/SDK-swift) |
| PHP | [PHP](packages/php/) | [Example](examples/php/) | [PHP reference](https://github.com/mozrin/blackclaw/wiki/SDK-php) |
| C | [C](packages/c/) | [Example](examples/c/) | [C interface](packages/c/include/blackclaw/census.h) |
| C++ | [C++](packages/cpp/) | [Example](examples/cpp/) | [C++ interface](packages/cpp/include/blackclaw/census.hpp) |
| C# | [.NET](packages/csharp/) | [Example](examples/csharp/) | [.NET interface](packages/csharp/CensusClient.cs) |
| VB.NET | [.NET](packages/csharp/) | [Example](examples/vbnet/) | [.NET interface](packages/csharp/CensusClient.cs) |
| GDScript | [Godot addon](packages/gdscript/) | [Example](examples/gdscript/) | [GDScript client](packages/gdscript/addons/blackclaw_census/census_client.gd) |

## Read a character in PHP

```php
use Blackclaw\Census\Read\Eq2Client\Eq2Client;

$eq2 = new Eq2Client(serviceId: 'example');
$character = $eq2->character('450971707027');

if ($character !== null) {
    echo $character->name, ' ', $character->level, PHP_EOL;
    echo $character->raw->locationdata?->world, PHP_EOL;
}
```

Use each SDK's collection interface to discover a namespace at runtime and
query any collection it exposes. A lookup without a projection leaves field
selection to Census. The typed helpers retain the original record as well.

See the [user wiki](https://github.com/mozrin/blackclaw/wiki) for setup, supported
games, query examples, and troubleshooting. The [OpenAPI contract](openapi/census.yaml)
covers collection discovery, record queries, supported counts, XML, and public
image files. See the [coverage inventory](openapi/COVERAGE.md) for live evidence
and namespace-specific limitations.

Use [Discussions](https://github.com/mozrin/blackclaw/discussions) for support and
ideas. Code contributions are by invitation. See [contribution
guidance](CONTRIBUTING.md) and the [security policy](SECURITY.md).

To regenerate the packages, run `python3 openapi/generate.py` from the repository
root with Docker available. See the [generation guide](openapi/README.md) for
fixture verification and how to add an SDK.
