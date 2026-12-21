<h1 align="left"><img src="assets/wordmark.png" width="420" alt="Blackclaw"></h1>

Blackclaw provides an OpenAPI contract and eight generated clients for the
public Daybreak Census API. Your application talks directly to Census.
Blackclaw is community-maintained and unaffiliated with Daybreak Game Company
or Darkpaw Games.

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

See the [user wiki](https://github.com/mozrin/blackclaw/wiki) for setup, supported
games, query examples, and troubleshooting. The [OpenAPI contract](openapi/census.yaml)
covers JSON collection discovery, record queries, and counts where available.

Use [Discussions](https://github.com/mozrin/blackclaw/discussions) for support and
ideas. Code contributions are by invitation. See [contribution
guidance](CONTRIBUTING.md) and the [security policy](SECURITY.md).

To regenerate the packages, run `python3 openapi/generate.py` from the repository
root with Docker available. The script validates the contract and builds the
Dart serializers. Make API changes in `openapi/` and regenerate the SDKs together.
