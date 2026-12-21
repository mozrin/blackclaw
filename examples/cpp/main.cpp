#include <cstdlib>
#include <iostream>
#include <string_view>

#include <blackclaw/census.hpp>

int main()
{
    const auto* configured_service = std::getenv("CENSUS_SERVICE_ID");
    const auto* service = configured_service ? configured_service : "example";
    const auto* base = std::getenv("CENSUS_BASE_URL");

    blackclaw::census_client census(service, base);
    const std::string ns = "ps2:v2";
    const auto inventory = census.discover(ns);
    const auto* entries = json_object_get(inventory.document(), "datatype_list");
    std::string collection;
    json_t* entry;
    std::size_t index;
    json_array_foreach(entries, index, entry) {
        const auto* name = json_string_value(json_object_get(entry, "name"));
        if (name && std::string_view(name) == "faction") {
            collection = name;
            break;
        }
    }
    if (collection.empty()) {
        return EXIT_FAILURE;
    }
    const auto reply = census.query(ns, collection, {{"faction_id", "1"}, {"c:limit", "1"}});
    const auto* record = json_array_get(json_object_get(reply.document(), "faction_list"), 0);
    const auto* faction = json_string_value(json_object_get(json_object_get(record, "name"), "en"));
    if (!faction) {
        return EXIT_FAILURE;
    }
    std::cout << faction << '\n';

    blackclaw::eq2_client eq2(service, base);
    const auto* id = std::getenv("CENSUS_CHARACTER_ID");
    const auto character = eq2.character(id ? id : "450971707027");
    if (!character) {
        return EXIT_FAILURE;
    }
    const auto* location = json_object_get(character->raw(), "locationdata");
    const auto* world = json_string_value(json_object_get(location, "world"));
    std::cout << character->id() << ' ' << character->name().value_or("") << ' '
              << character->level().value_or(0) << ' ' << (world ? world : "") << '\n';
}
