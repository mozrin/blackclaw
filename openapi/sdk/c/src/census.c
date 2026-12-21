#include "blackclaw/census.h"
#include "census_routes.h"
#include "census_internal.h"

#include <curl/curl.h>
#include <curl/mprintf.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

struct bc_client {
    char *service_id;
    char *base_url;
};

typedef struct {
    unsigned char *data;
    size_t length;
} buffer;

bc_status bc_initialize(void)
{
    return curl_global_init(CURL_GLOBAL_DEFAULT) == CURLE_OK ? BC_OK : BC_TRANSPORT_ERROR;
}

void bc_cleanup(void)
{
    curl_global_cleanup();
}

bc_client *bc_client_create(const char *service_id, const char *base_url)
{
    if (!service_id || !*service_id) {
        return NULL;
    }
    bc_client *client = calloc(1, sizeof(*client));
    if (!client) {
        return NULL;
    }
    client->service_id = bc_copy_string(service_id);
    client->base_url = bc_copy_string(base_url ? base_url : "https://census.daybreakgames.com");
    if (!client->service_id || !client->base_url) {
        bc_client_free(client);
        return NULL;
    }
    size_t length = strlen(client->base_url);
    while (length && client->base_url[length - 1] == '/') {
        client->base_url[--length] = '\0';
    }
    return client;
}

void bc_client_free(bc_client *client)
{
    if (client) {
        free(client->service_id);
        free(client->base_url);
        free(client);
    }
}

void bc_result_free(bc_result *result)
{
    if (result) {
        free((void *) result->body);
        json_decref((json_t *) result->document);
        *result = (bc_result){0};
    }
}

static size_t append_bytes(char *bytes, size_t item_size, size_t items, void *context)
{
    buffer *destination = context;
    if (item_size && items > (SIZE_MAX - destination->length - 1) / item_size) {
        return 0;
    }
    const size_t size = item_size * items;
    if (!size) {
        return 0;
    }
    unsigned char *data = realloc(destination->data, destination->length + size + 1);
    if (!data) {
        return 0;
    }
    memcpy(data + destination->length, bytes, size);
    destination->length += size;
    data[destination->length] = '\0';
    destination->data = data;
    return size;
}

static CURLUcode add_query(CURLU *url, const bc_query_parameter *query, size_t count)
{
    for (size_t index = 0; index < count; ++index) {
        const char *name = query[index].name;
        const char *value = query[index].value;
        if (!name || !value || !*name || strchr(name, '=')) {
            return CURLUE_BAD_QUERY;
        }
        char *pair = curl_maprintf("%s=%s", name, value);
        if (!pair) {
            return CURLUE_OUT_OF_MEMORY;
        }
        CURLUcode error = curl_url_set(url, CURLUPART_QUERY, pair, CURLU_APPENDQUERY | CURLU_URLENCODE);
        curl_free(pair);
        if (error) {
            return error;
        }
    }
    return CURLUE_OK;
}

static CURLU *build_url(CURL *curl, const bc_client *client, const char *route,
    const char *const segments[], size_t segment_count, const bc_query_parameter *query, size_t query_size)
{
    char *encoded[4] = {0};
    CURLU *url = NULL;
    char *path = NULL;
    char *address = NULL;
    for (size_t index = 0; index < segment_count; ++index) {
        const char *segment = segments[index];
        if (!segment || !*segment || !strcmp(segment, ".") || !strcmp(segment, "..")) {
            goto finish;
        }
        encoded[index] = curl_easy_escape(curl, segment, 0);
        if (!encoded[index]) {
            goto finish;
        }
    }
    path = curl_maprintf(route, encoded[0], encoded[1], encoded[2], encoded[3]);
    if (!path) {
        goto finish;
    }
    address = curl_maprintf("%s%s", client->base_url, path);
    if (!address) {
        goto finish;
    }
    url = curl_url();
    if (url && (curl_url_set(url, CURLUPART_URL, address, 0) || add_query(url, query, query_size))) {
        curl_url_cleanup(url);
        url = NULL;
    }

finish:
    curl_free(address);
    curl_free(path);
    for (size_t index = 0; index < segment_count; ++index) {
        curl_free(encoded[index]);
    }
    return url;
}

static bool census_error(const json_t *document)
{
    const char *fields[] = {"error", "errorCode", "errorMessage"};
    for (size_t index = 0; index < sizeof(fields) / sizeof(fields[0]); ++index) {
        const json_t *value = json_object_get(document, fields[index]);
        if (value && !json_is_null(value)) {
            return true;
        }
    }
    return false;
}

static bc_result request(const bc_client *client, const char *route, const char *const segments[],
    size_t segment_count, const bc_query_parameter *query, size_t query_size, bool json)
{
    if (!client || (!query && query_size)) {
        return (bc_result){.status = BC_INVALID_REQUEST};
    }
    CURL *curl = curl_easy_init();
    if (!curl) {
        return (bc_result){.status = BC_TRANSPORT_ERROR};
    }
    CURLU *url = build_url(curl, client, route, segments, segment_count, query, query_size);
    if (!url) {
        curl_easy_cleanup(curl);
        return (bc_result){.status = BC_INVALID_REQUEST};
    }

    buffer body = {0};
    bc_result result = {0};
    curl_easy_setopt(curl, CURLOPT_CURLU, url);
    curl_easy_setopt(curl, CURLOPT_PROTOCOLS_STR, "http,https");
    curl_easy_setopt(curl, CURLOPT_TIMEOUT, 30L);
    curl_easy_setopt(curl, CURLOPT_NOSIGNAL, 1L);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, append_bytes);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &body);
    const CURLcode status = curl_easy_perform(curl);
    curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &result.http_status);
    curl_easy_cleanup(curl);
    curl_url_cleanup(url);

    result.body = body.data;
    result.body_size = body.length;
    if (status != CURLE_OK) {
        result.status = BC_TRANSPORT_ERROR;
    } else if (result.http_status < 200 || result.http_status >= 300) {
        result.status = BC_HTTP_ERROR;
    } else if (json) {
        result.document = json_loadb((const char *) body.data, body.length, JSON_REJECT_DUPLICATES, NULL);
        if (!json_is_object(result.document)) {
            result.status = BC_INVALID_DOCUMENT;
        } else if (census_error(result.document)) {
            result.status = BC_CENSUS_ERROR;
        }
    }
    return result;
}

bc_result bc_discover(const bc_client *client, const char *namespace_name)
{
    const char *segments[] = {client ? client->service_id : NULL, namespace_name};
    return request(client, BC_DISCOVER_COLLECTIONS, segments, 2, NULL, 0, true);
}

bc_result bc_query(const bc_client *client, const char *namespace_name, const char *collection,
    const bc_query_parameter *query, size_t query_size)
{
    const char *segments[] = {client ? client->service_id : NULL, namespace_name, collection};
    return request(client, BC_QUERY_COLLECTION, segments, 3, query, query_size, true);
}

bc_result bc_lookup(const bc_client *client, const char *namespace_name, const char *collection,
    const char *identifier, const bc_query_parameter *query, size_t query_size)
{
    const char *segments[] = {client ? client->service_id : NULL, namespace_name, collection, identifier};
    return request(client, BC_LOOKUP_RECORD, segments, 4, query, query_size, true);
}

bc_result bc_count(const bc_client *client, const char *namespace_name, const char *collection,
    const bc_query_parameter *query, size_t query_size)
{
    const char *segments[] = {client ? client->service_id : NULL, namespace_name, collection};
    bc_result result = request(client, BC_COUNT_COLLECTION, segments, 3, query, query_size, true);
    if (result.status == BC_OK) {
        const json_t *count = json_object_get(result.document, "count");
        if (!json_is_integer(count)) {
            result.status = BC_INVALID_DOCUMENT;
        } else if (json_integer_value(count) < 0) {
            result.status = BC_UNSUPPORTED;
        }
    }
    return result;
}

bc_result bc_discover_xml(const bc_client *client, const char *namespace_name)
{
    const char *segments[] = {client ? client->service_id : NULL, namespace_name};
    return request(client, BC_DISCOVER_COLLECTIONS_XML, segments, 2, NULL, 0, false);
}

bc_result bc_collection_xml(const bc_client *client, const char *namespace_name, const char *collection,
    bool count, const bc_query_parameter *query, size_t query_size)
{
    const char *segments[] = {client ? client->service_id : NULL, count ? "count" : "get", namespace_name, collection};
    return request(client, BC_READ_COLLECTION_XML, segments, 4, query, query_size, false);
}

bc_result bc_lookup_xml(const bc_client *client, const char *namespace_name, const char *collection,
    const char *identifier, const bc_query_parameter *query, size_t query_size)
{
    const char *segments[] = {client ? client->service_id : NULL, namespace_name, collection, identifier};
    return request(client, BC_LOOKUP_RECORD_XML, segments, 4, query, query_size, false);
}

bc_result bc_image(const bc_client *client, const char *product, const char *directory, const char *filename)
{
    const char *segments[] = {product, directory, filename};
    return request(client, BC_GET_IMAGE_FILE, segments, 3, NULL, 0, false);
}
