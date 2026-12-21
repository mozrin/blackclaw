#include "blackclaw/census.h"

#include <curl/curl.h>
#include <curl/mprintf.h>
#include <stdlib.h>

static json_t *string_list(const char *const *values, size_t count)
{
    json_t *array = json_array();
    if (!array) {
        return NULL;
    }
    for (size_t index = 0; index < count; ++index) {
        if (!values || !values[index] || json_array_append_new(array, json_string(values[index]))) {
            json_decref(array);
            return NULL;
        }
    }
    return array;
}

bc_status bc_event_subscription_create(const char *service_id, const bc_event_filter *filter,
    bc_event_subscription *subscription)
{
    if (!subscription) {
        return BC_INVALID_REQUEST;
    }
    *subscription = (bc_event_subscription){0};
    if (!service_id || !*service_id || !filter || (!filter->character_count && !filter->world_count)) {
        return BC_INVALID_REQUEST;
    }

    char *environment = curl_easy_escape(NULL, filter->environment ? filter->environment : "ps2", 0);
    char *service = curl_easy_escape(NULL, service_id, 0);
    if (environment && service) {
        subscription->url = curl_maprintf("@CENSUS_EVENT_ENDPOINT@?environment=%s&service-id=s%%3A%s",
            environment, service);
    }
    curl_free(environment);
    curl_free(service);

    json_t *characters = string_list(filter->characters, filter->character_count);
    json_t *worlds = string_list(filter->worlds, filter->world_count);
    json_t *events = filter->event_names ? string_list(filter->event_names, filter->event_count)
        : json_pack("[s]", "all");
    if (subscription->url && characters && worlds && events) {
        json_t *message = json_pack("{s:s,s:s,s:o,s:o,s:o,s:b}",
            "service", "@CENSUS_EVENT_SERVICE@", "action", "@CENSUS_EVENT_ACTION@",
            "characters", characters, "worlds", worlds, "eventNames", events,
            "logicalAndCharactersWithWorlds", filter->match_both);
        if (message) {
            subscription->message = json_dumps(message, JSON_COMPACT);
            json_decref(message);
        }
    } else {
        json_decref(characters);
        json_decref(worlds);
        json_decref(events);
    }
    if (!subscription->message) {
        bc_event_subscription_free(subscription);
        return BC_OUT_OF_MEMORY;
    }
    return BC_OK;
}

void bc_event_subscription_free(bc_event_subscription *subscription)
{
    if (subscription) {
        curl_free((void *) subscription->url);
        free((void *) subscription->message);
        *subscription = (bc_event_subscription){0};
    }
}

bc_result bc_event_decode(const char *frame, size_t size)
{
    bc_result result = {0};
    if (frame && size) {
        result.document = json_loadb(frame, size, JSON_REJECT_DUPLICATES, NULL);
    }
    if (!json_is_object(result.document)) {
        result.status = BC_INVALID_DOCUMENT;
    }
    return result;
}
