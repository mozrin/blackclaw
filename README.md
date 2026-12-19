# Blackclaw

Blackclaw provides an OpenAPI contract and generated clients for the public
Daybreak Census API. Your application talks directly to Census. Blackclaw is
community-maintained and unaffiliated with Daybreak Game Company or Darkpaw Games.

| SDK | Package source | Runnable example |
| --- | --- | --- |
| Dart with Dio | [Dart package](packages/dart-dio/) | [Dart example](examples/dart-dio/main.dart) |
| TypeScript with Axios | [npm package](packages/typescript-axios/) | [TypeScript example](examples/typescript-axios/main.ts) |
| Python | [Python package](packages/python/) | [Python example](examples/python/main.py) |

See the [user wiki](https://github.com/mozrin/blackclaw/wiki) for setup, supported
games, query examples, and troubleshooting. The [OpenAPI contract](openapi/census.yaml)
covers JSON collection discovery, record queries, and counts where available.

To regenerate the packages, run `python3 openapi/generate.py` from the repository
root with Docker available. The script validates the contract and builds the
Dart serializers. Make API changes in `openapi/` and regenerate the SDKs together.
