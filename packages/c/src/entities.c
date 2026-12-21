#include "blackclaw/census.h"
#include "census_internal.h"

#include <errno.h>
#include <stdio.h>

struct bc_character {
    char *id;
    const char *name;
    bool has_level;
    long long level;
    json_t *raw;
};

static char *copy_record_id(const json_t *record, const char *key, const char *fallback)
{
    const json_t *identifier = json_object_get(record, key);
    if (json_is_integer(identifier)) {
        char storage[32];
        snprintf(storage, sizeof(storage), "%" JSON_INTEGER_FORMAT, json_integer_value(identifier));
        return bc_copy_string(storage);
    }
    const char *text = json_string_value(identifier);
    return bc_copy_string(text ? text : fallback);
}

static bool character_level(const json_t *level, long long *value)
{
    if (json_is_integer(level)) {
        *value = json_integer_value(level);
        return true;
    }
    const char *rank = json_string_value(level);
    if (!rank || !*rank) {
        return false;
    }
    char *end = NULL;
    errno = 0;
    *value = strtoll(rank, &end, 10);
    return errno != ERANGE && end != rank && *end == '\0';
}

static bool namespace_is(const char *name, const char *product)
{
    const size_t length = strlen(product);
    return strncmp(name, product, length) == 0 && (name[length] == ':' || name[length] == '\0');
}

bc_status bc_character_lookup(const bc_client *client, const char *namespace_name,
    const char *id, bc_character **character)
{
    if (!character) {
        return BC_INVALID_REQUEST;
    }
    *character = NULL;
    if (!namespace_name || !id || !*id) {
        return BC_INVALID_REQUEST;
    }
    const bool eq2 = !strcmp(namespace_name, BC_NAMESPACE_EQ2);
    const bc_query_parameter filters[] = {{"character_id", id}, {"c:limit", "1"}};
    bc_result response = eq2 ? bc_lookup(client, namespace_name, "character", id, NULL, 0)
        : bc_query(client, namespace_name, "character", filters, 2);
    bc_status status = response.status;
    if (status != BC_OK) {
        bc_result_free(&response);
        return status;
    }

    const json_t *rows = json_object_get(response.document, "character_list");
    json_t *record = json_array_get(rows, 0);
    if (!json_is_object(record)) {
        status = json_is_array(rows) && !json_array_size(rows) ? BC_NOT_FOUND : BC_INVALID_DOCUMENT;
        bc_result_free(&response);
        return status;
    }

    bc_character *result = calloc(1, sizeof(*result));
    if (!result) {
        bc_result_free(&response);
        return BC_OUT_OF_MEMORY;
    }
    result->id = copy_record_id(record, eq2 ? "id" : "character_id", id);
    if (!result->id) {
        free(result);
        bc_result_free(&response);
        return BC_OUT_OF_MEMORY;
    }
    const json_t *name = json_object_get(record, "name");
    result->name = json_string_value(json_is_object(name) ? json_object_get(name, "first") : name);
    const json_t *level = json_object_get(record, "level");
    if (eq2) {
        level = json_object_get(json_object_get(record, "type"), "level");
    } else if (namespace_is(namespace_name, "ps2") || namespace_is(namespace_name, "ps2ps4us")
        || namespace_is(namespace_name, "ps2ps4eu")) {
        level = json_object_get(json_object_get(record, "battle_rank"), "value");
    }
    result->has_level = character_level(level, &result->level);
    result->raw = json_incref(record);
    *character = result;
    bc_result_free(&response);
    return BC_OK;
}

void bc_character_free(bc_character *character)
{
    if (character) {
        free(character->id);
        json_decref(character->raw);
        free(character);
    }
}

const char *bc_character_id(const bc_character *character)
{
    return character->id;
}

const char *bc_character_name(const bc_character *character)
{
    return character->name;
}

bool bc_character_level(const bc_character *character, long long *level)
{
    if (!character->has_level || !level) {
        return false;
    }
    *level = character->level;
    return true;
}

const json_t *bc_character_raw(const bc_character *character)
{
    return character->raw;
}

struct bc_tournament {
    char *id;
    const char *description;
    json_t *raw;
};

bc_status bc_tournament_lookup(const bc_client *client, const char *id, bc_tournament **tournament)
{
    if (!tournament) {
        return BC_INVALID_REQUEST;
    }
    *tournament = NULL;
    if (!id || !*id) {
        return BC_INVALID_REQUEST;
    }
    const bc_query_parameter filters[] = {{"tournamentid", id}, {"c:limit", "1"}};
    bc_result response = bc_query(client, BC_NAMESPACE_MTGO, "tournament_calendar", filters, 2);
    if (response.status != BC_OK) {
        const bc_status status = response.status;
        bc_result_free(&response);
        return status;
    }
    const json_t *rows = json_object_get(response.document, "tournament_calendar_list");
    json_t *record = json_array_get(rows, 0);
    if (!json_is_object(record)) {
        const bc_status status = json_is_array(rows) && !json_array_size(rows) ? BC_NOT_FOUND : BC_INVALID_DOCUMENT;
        bc_result_free(&response);
        return status;
    }

    bc_tournament *result = calloc(1, sizeof(*result));
    if (!result) {
        bc_result_free(&response);
        return BC_OUT_OF_MEMORY;
    }
    result->id = copy_record_id(record, "tournamentid", id);
    if (!result->id) {
        free(result);
        bc_result_free(&response);
        return BC_OUT_OF_MEMORY;
    }
    result->description = json_string_value(json_object_get(record, "description"));
    result->raw = json_incref(record);
    *tournament = result;
    bc_result_free(&response);
    return BC_OK;
}

void bc_tournament_free(bc_tournament *tournament)
{
    if (tournament) {
        free(tournament->id);
        json_decref(tournament->raw);
        free(tournament);
    }
}

const char *bc_tournament_id(const bc_tournament *tournament)
{
    return tournament->id;
}

const char *bc_tournament_description(const bc_tournament *tournament)
{
    return tournament->description;
}

const json_t *bc_tournament_raw(const bc_tournament *tournament)
{
    return tournament->raw;
}
