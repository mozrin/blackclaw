#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <blackclaw/census.h>

static int read_example(const bc_client *client, const char *id)
{
    const char *namespace_name = "ps2:v2";
    bc_result inventory = bc_discover(client, namespace_name);
    if (inventory.status != BC_OK) {
        bc_result_free(&inventory);
        return EXIT_FAILURE;
    }
    const json_t *entries = json_object_get(inventory.document, "datatype_list");
    const char *collection = NULL;
    json_t *entry;
    size_t index;
    json_array_foreach(entries, index, entry) {
        const char *name = json_string_value(json_object_get(entry, "name"));
        if (name && strcmp(name, "faction") == 0) {
            collection = name;
            break;
        }
    }
    if (!collection) {
        bc_result_free(&inventory);
        return EXIT_FAILURE;
    }
    const bc_query_parameter filters[] = {{"faction_id", "1"}, {"c:limit", "1"}};
    bc_result reply = bc_query(client, namespace_name, collection, filters, 2);
    bc_result_free(&inventory);
    const json_t *record = json_array_get(json_object_get(reply.document, "faction_list"), 0);
    const char *faction = json_string_value(json_object_get(json_object_get(record, "name"), "en"));
    if (reply.status != BC_OK || !faction) {
        bc_result_free(&reply);
        return EXIT_FAILURE;
    }
    puts(faction);
    bc_result_free(&reply);

    bc_character *character = NULL;
    if (bc_character_lookup(client, "eq2", id, &character) != BC_OK) {
        return EXIT_FAILURE;
    }
    const json_t *location = json_object_get(bc_character_raw(character), "locationdata");
    const char *world = json_string_value(json_object_get(location, "world"));
    const char *name = bc_character_name(character);
    long long level;
    if (bc_character_level(character, &level)) {
        printf("%s %s %lld %s\n", bc_character_id(character), name ? name : "", level, world ? world : "");
    }
    bc_character_free(character);
    return EXIT_SUCCESS;
}

int main(void)
{
    if (bc_initialize() != BC_OK) {
        return EXIT_FAILURE;
    }
    const char *service = getenv("CENSUS_SERVICE_ID");
    const char *id = getenv("CENSUS_CHARACTER_ID");
    bc_client *client = bc_client_create(service ? service : "example", getenv("CENSUS_BASE_URL"));
    const int status = client ? read_example(client, id ? id : "450971707027") : EXIT_FAILURE;
    bc_client_free(client);
    bc_cleanup();
    return status;
}
