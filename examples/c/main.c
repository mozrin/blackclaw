#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <blackclaw/census.h>

static int read_example(const bc_client *client, const char *id)
{
    const char *namespace_name = BC_NAMESPACE_PS2_PC;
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
    if (bc_character_lookup(client, BC_NAMESPACE_EQ2, id, &character) != BC_OK) {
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

static int event_example(const bc_client *client, const char *service, const char *frame)
{
    bc_tournament *tournament;
    if (bc_tournament_lookup(client, "9007199254740993", &tournament) != BC_OK) {
        return EXIT_FAILURE;
    }
    const char *description = bc_tournament_description(tournament);
    printf("Tournament: %s\n", description ? description : "");
    bc_tournament_free(tournament);

    const char *characters[] = {"9007199254740997"};
    const char *events[] = {"PlayerLogin"};
    const bc_event_filter filter = {
        .characters = characters, .character_count = 1, .event_names = events, .event_count = 1
    };
    bc_event_subscription subscription;
    if (bc_event_subscription_create(service, &filter, &subscription) != BC_OK) {
        return EXIT_FAILURE;
    }
    const bool valid = strstr(subscription.message, "PlayerLogin") != NULL;
    bc_event_subscription_free(&subscription);
    bc_result result = bc_event_decode(frame, strlen(frame));
    const json_t *id = json_object_get(json_object_get(result.document, "payload"), "character_id");
    if (valid && result.status == BC_OK && json_is_integer(id)) {
        printf("Event: %" JSON_INTEGER_FORMAT "\n", json_integer_value(id));
        bc_result_free(&result);
        return EXIT_SUCCESS;
    }
    bc_result_free(&result);
    return EXIT_FAILURE;
}

int main(void)
{
    if (bc_initialize() != BC_OK) {
        return EXIT_FAILURE;
    }
    const char *service = getenv("CENSUS_SERVICE_ID");
    const char *id = getenv("CENSUS_CHARACTER_ID");
    service = service ? service : "example";
    bc_client *client = bc_client_create(service, getenv("CENSUS_BASE_URL"));
    int status = client ? read_example(client, id ? id : "450971707027") : EXIT_FAILURE;
    const char *frame = getenv("CENSUS_EVENT_FIXTURE");
    if (frame && status == EXIT_SUCCESS) {
        status = event_example(client, service, frame);
    }
    bc_client_free(client);
    bc_cleanup();
    return status;
}
