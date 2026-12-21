# Blackclaw for C

This package builds with CMake, a C11 compiler, libcurl 7.85 or newer, and
Jansson 2.12 or newer. Use the CMake target `Blackclaw::C`.

```sh
cmake -S examples/c -B build/c-example
cmake --build build/c-example
./build/c-example/blackclaw-c-example
```

Call `bc_initialize` before worker threads start and `bc_cleanup` after all
workers finish. A client copies the base URL and service ID at construction.
Free the client with `bc_client_free`. A `bc_result` owns its body and parsed
document. Free it once with `bc_result_free`. A character returned by
`bc_character_lookup` is separately owned and must be freed with
`bc_character_free`. The name, ID and raw record returned by its accessors
are borrowed until the character is freed.

Tournament results follow the same ownership model. Release a result from
`bc_tournament_lookup` with `bc_tournament_free`. A WebSocket subscription's
URL and subscribe frame are owned by `bc_event_subscription` and are freed
together with `bc_event_subscription_free`. Event decoding returns the
usual `bc_result`.

Query arguments are ordered pairs, so callers can supply the same field
twice for a range filter. JSON numbers within Jansson's signed integer range
retain their exact digits. Numeric strings retain their original shape.
Census errors, HTTP failures, empty character lookups and unsupported
counts have distinct status values.
