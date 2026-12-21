#ifndef BLACKCLAW_CENSUS_H
#define BLACKCLAW_CENSUS_H

#include <stdbool.h>
#include <stddef.h>

#include <jansson.h>

#define BC_NAMESPACE_EQ2 "@CENSUS_NAMESPACE_EQ2@"
#define BC_NAMESPACE_PS2_PC "@CENSUS_NAMESPACE_PS2_PC@"
#define BC_NAMESPACE_PS2_PLAYSTATION_US "@CENSUS_NAMESPACE_PS2_PLAYSTATION_US@"
#define BC_NAMESPACE_PS2_PLAYSTATION_EU "@CENSUS_NAMESPACE_PS2_PLAYSTATION_EU@"
#define BC_NAMESPACE_DCUO "@CENSUS_NAMESPACE_DCUO@"
#define BC_NAMESPACE_MTGO "@CENSUS_NAMESPACE_MTGO@"

#ifdef __cplusplus
extern "C" {
#endif

typedef struct bc_client bc_client;
typedef struct bc_character bc_character;
typedef struct bc_tournament bc_tournament;

typedef enum {
    BC_OK,
    BC_INVALID_REQUEST,
    BC_OUT_OF_MEMORY,
    BC_TRANSPORT_ERROR,
    BC_HTTP_ERROR,
    BC_CENSUS_ERROR,
    BC_INVALID_DOCUMENT,
    BC_NOT_FOUND,
    BC_UNSUPPORTED
} bc_status;

typedef struct {
    const char *name;
    const char *value;
} bc_query_parameter;

typedef struct {
    bc_status status;
    long http_status;
    const unsigned char *body;
    size_t body_size;
    const json_t *document;
} bc_result;

/* Initialize before launching worker threads and clean up after they finish. */
bc_status bc_initialize(void);
void bc_cleanup(void);

/* The client copies its arguments. Pass NULL for the default Census base URL. */
bc_client *bc_client_create(const char *service_id, const char *base_url);
void bc_client_free(bc_client *client);

/* Each result owns body and document until bc_result_free is called. Do not copy it. */
void bc_result_free(bc_result *result);
bc_result bc_discover(const bc_client *client, const char *namespace_name);
bc_result bc_query(const bc_client *client, const char *namespace_name, const char *collection,
    const bc_query_parameter *query, size_t query_size);
bc_result bc_lookup(const bc_client *client, const char *namespace_name, const char *collection,
    const char *identifier, const bc_query_parameter *query, size_t query_size);
bc_result bc_count(const bc_client *client, const char *namespace_name, const char *collection,
    const bc_query_parameter *query, size_t query_size);
bc_result bc_discover_xml(const bc_client *client, const char *namespace_name);
bc_result bc_collection_xml(const bc_client *client, const char *namespace_name, const char *collection,
    bool count, const bc_query_parameter *query, size_t query_size);
bc_result bc_lookup_xml(const bc_client *client, const char *namespace_name, const char *collection,
    const char *identifier, const bc_query_parameter *query, size_t query_size);
bc_result bc_image(const bc_client *client, const char *product, const char *directory, const char *filename);

/* On success the caller owns *character. Returned properties are borrowed. */
bc_status bc_character_lookup(const bc_client *client, const char *namespace_name,
    const char *id, bc_character **character);
void bc_character_free(bc_character *character);
const char *bc_character_id(const bc_character *character);
const char *bc_character_name(const bc_character *character);
bool bc_character_level(const bc_character *character, long long *level);
const json_t *bc_character_raw(const bc_character *character);

/* On success the caller owns *tournament. Returned properties are borrowed. */
bc_status bc_tournament_lookup(const bc_client *client, const char *id, bc_tournament **tournament);
void bc_tournament_free(bc_tournament *tournament);
const char *bc_tournament_id(const bc_tournament *tournament);
const char *bc_tournament_description(const bc_tournament *tournament);
const json_t *bc_tournament_raw(const bc_tournament *tournament);

typedef struct {
    const char *environment;
    const char *const *characters;
    size_t character_count;
    const char *const *worlds;
    size_t world_count;
    const char *const *event_names;
    size_t event_count;
    bool match_both;
} bc_event_filter;

typedef struct {
    const char *url;
    const char *message;
} bc_event_subscription;

/* Open a WebSocket to url and send message. Free the owned strings together. */
bc_status bc_event_subscription_create(const char *service_id, const bc_event_filter *filter,
    bc_event_subscription *subscription);
void bc_event_subscription_free(bc_event_subscription *subscription);
bc_result bc_event_decode(const char *frame, size_t size);

#ifdef __cplusplus
}
#endif

#endif
