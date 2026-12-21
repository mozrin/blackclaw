# Blackclaw for C++

The C++17 package wraps the native Census client and provides the CMake target
`Blackclaw::Cpp`. It uses libcurl and Jansson through the C package. Results
and characters release their underlying storage when they leave scope.
Keep the owning object alive while using its document pointer or string view.

```sh
cmake -S examples/cpp -B build/cpp-example
cmake --build build/cpp-example
./build/cpp-example/blackclaw-cpp-example
```

Use `blackclaw::census_client` for runtime namespaces and collections and
`blackclaw::eq2_client` for EverQuest II character lookups.
`blackclaw::event_subscription` supplies a URL and subscribe frame to a
PlanetSide 2 WebSocket and owns both strings while it is in scope.
