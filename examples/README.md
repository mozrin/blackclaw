# Run the Blackclaw SDK examples

Run the commands below from the repository root. Each example discovers the
PlanetSide 2 PC faction collection at runtime, queries faction ID `1`, then
prints the name, level, and available location data from an EverQuest II
character. Use `CENSUS_SERVICE_ID` to supply a registered Daybreak service ID
without the `s:` prefix and `CENSUS_CHARACTER_ID` to select another EQ2 character.
The default service ID, `example`, is for brief tests.

The [wiki query guide](https://github.com/mozrin/blackclaw/wiki/Query-guide)
explains the Census filters, projections, and count behavior shared by all SDKs.

## C

Install CMake, a C11 compiler, pkg-config, libcurl, and Jansson. The example
owns the response and character objects. Call `bc_result_free` and
`bc_character_free` when finished.

```sh
cmake -S examples/c -B build/c-example
cmake --build build/c-example
./build/c-example/blackclaw-c-example
```

## C++

Install CMake, a C++17 compiler, pkg-config, libcurl, and Jansson. The C++
example's response and character wrappers manage their own storage.

```sh
cmake -S examples/cpp -B build/cpp-example
cmake --build build/cpp-example
./build/cpp-example/blackclaw-cpp-example
```

## C#

Use the .NET 10 SDK. The example uses `CensusClient` for discovery and queries
and `Eq2Client` for the typed lookup.

```sh
dotnet run --project examples/csharp/Example.csproj
```

## Dart with Dio

Use Dart 3.8 or later. The example's path dependency loads the local Dio SDK.

```sh
cd examples/dart-dio
dart pub get
dart run main.dart
```

## Go

Use Go 1.23 or later. The example's module uses the checked-out Go SDK.

```sh
cd examples/go
go run .
```

## GDScript

Use Godot 4.7.2. Copy the local addon into the example project and run it
headlessly. The project uses a scene-tree node for asynchronous HTTP requests.

```sh
mkdir -p examples/gdscript/addons
cp -R packages/gdscript/addons/blackclaw_census examples/gdscript/addons/
godot --headless --path examples/gdscript --script main.gd
```

## Kotlin

Use JDK 21 and Gradle 8.14. The example loads the SDK as an included Gradle
build.

```sh
gradle -p examples/kotlin run
```

## PHP

Use PHP 8.4.27 or 8.5.12 or a later patch in either supported series, with
Composer and the extensions declared by the SDK.

```sh
composer install --working-dir=packages/php
php examples/php/main.php
```

## Python

Use Python 3.10 or later. The example closes its generated API client after the
queries finish.

```sh
python3 -m venv .venv
.venv/bin/python -m pip install ./packages/python
.venv/bin/python examples/python/main.py
```

## Rust

Use a current stable Rust toolchain with Cargo. The example builds the local
SDK as a path dependency.

```sh
cargo run --manifest-path examples/rust/Cargo.toml
```

## Swift

Use Swift 6 and Swift Package Manager. The example depends on the checked-out
Swift SDK.

```sh
swift run --package-path examples/swift/census-example Example
```

## TypeScript with Axios

Use Node.js 24 and npm. Installing dependencies builds the local Axios SDK.

```sh
npm --prefix packages/typescript-axios install
node examples/typescript-axios/main.ts
```

## VB.NET

Use the .NET 10 SDK. The Visual Basic project references the same assembly as
the C# example.

```sh
dotnet run --project examples/vbnet/Example.vbproj
```
