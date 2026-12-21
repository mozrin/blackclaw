// Package read provides read-only lookups backed by the generated Census API.
package read

import (
	"context"
	"encoding/json"
	"fmt"
	"net/url"
	"strconv"
	"strings"

	census "github.com/mozrin/blackclaw/packages/go"
)

const (
	NamespaceEQ2              = "@CENSUS_NAMESPACE_EQ2@"
	NamespacePS2PC            = "@CENSUS_NAMESPACE_PS2_PC@"
	NamespacePS2PlayStationUS = "@CENSUS_NAMESPACE_PS2_PLAYSTATION_US@"
	NamespacePS2PlayStationEU = "@CENSUS_NAMESPACE_PS2_PLAYSTATION_EU@"
	NamespaceDCUO             = "@CENSUS_NAMESPACE_DCUO@"
	NamespaceMTGO             = "@CENSUS_NAMESPACE_MTGO@"
)

// CensusError carries an upstream error reported with HTTP 200.
type CensusError struct {
	Document map[string]any
}

func (e *CensusError) Error() string {
	for _, key := range []string{"errorMessage", "error", "errorCode"} {
		if value, ok := e.Document[key].(string); ok && value != "" {
			return value
		}
	}
	return "Census reported an error"
}

// Client reads any public Census namespace through a configured generated client.
type Client struct {
	serviceID string
	api       *census.PublicCensusAPIService
}

// NewClient uses the transport and server configuration of the generated client.
func NewClient(serviceID string, client *census.APIClient) *Client {
	return &Client{serviceID: serviceID, api: client.PublicCensusAPI}
}

func (c *Client) Discover(ctx context.Context, namespace string) (map[string]any, error) {
	document, _, err := c.api.DiscoverCollections(ctx, c.serviceID, namespace).Execute()
	return check(document, err)
}

func (c *Client) Query(ctx context.Context, namespace string, collection string, query url.Values) (map[string]any, error) {
	document, _, err := c.api.QueryCollection(ctx, c.serviceID, namespace, collection).QueryPairs(query).Execute()
	return check(document, err)
}

func (c *Client) Lookup(ctx context.Context, namespace string, collection string, id string, query url.Values) (map[string]any, error) {
	document, _, err := c.api.LookupRecord(ctx, c.serviceID, namespace, collection, id).QueryPairs(query).Execute()
	return check(document, err)
}

// Count returns nil when Census reports that the operation is unsupported.
func (c *Client) Count(ctx context.Context, namespace string, collection string, query url.Values) (*int64, error) {
	document, _, err := c.api.CountCollection(ctx, c.serviceID, namespace, collection).QueryPairs(query).Execute()
	document, err = check(document, err)
	if err != nil {
		return nil, err
	}
	value, err := strconv.ParseInt(numberText(document["count"]), 10, 64)
	if err != nil {
		return nil, fmt.Errorf("invalid Census count: %w", err)
	}
	if value < 0 {
		return nil, nil
	}
	return &value, nil
}

// Character holds common fields and the source record with exact JSON numbers.
type Character struct {
	ID    string
	Name  *string
	Level *int64
	Raw   map[string]any
}

// Character reads a character, returning nil when Census reports an empty list.
func (c *Client) Character(ctx context.Context, namespace string, id string) (*Character, error) {
	var document map[string]any
	var err error
	if namespace == NamespaceEQ2 {
		document, err = c.Lookup(ctx, namespace, "character", id, nil)
	} else {
		document, err = c.Query(ctx, namespace, "character", url.Values{"character_id": {id}, "c:limit": {"1"}})
	}
	if err != nil {
		return nil, err
	}
	record, err := firstRecord(document, "character_list")
	if record == nil || err != nil {
		return nil, err
	}

	idKey, level := "character_id", record["level"]
	switch strings.SplitN(namespace, ":", 2)[0] {
	case "eq2":
		idKey, level = "id", child(record, "type", "level")
	case "ps2", "ps2ps4us", "ps2ps4eu":
		level = child(record, "battle_rank", "value")
	}
	character := &Character{ID: numberText(record[idKey]), Raw: record}
	if character.ID == "" {
		character.ID = id
	}

	name := record["name"]
	if _, ok := name.(map[string]any); ok {
		name = child(record, "name", "first")
	}
	if value, ok := name.(string); ok {
		character.Name = &value
	}
	if value, err := strconv.ParseInt(numberText(level), 10, 64); err == nil {
		character.Level = &value
	}
	return character, nil
}

// Tournament holds common calendar fields and the complete Magic Online record.
type Tournament struct {
	ID          string
	Description *string
	Raw         map[string]any
}

// Tournament reads a Magic Online calendar entry by identifier.
func (c *Client) Tournament(ctx context.Context, id string) (*Tournament, error) {
	document, err := c.Query(ctx, NamespaceMTGO, "tournament_calendar", url.Values{"tournamentid": {id}, "c:limit": {"1"}})
	if err != nil {
		return nil, err
	}
	record, err := firstRecord(document, "tournament_calendar_list")
	if record == nil || err != nil {
		return nil, err
	}
	tournament := &Tournament{ID: numberText(record["tournamentid"]), Raw: record}
	if tournament.ID == "" {
		tournament.ID = id
	}
	if value, ok := record["description"].(string); ok {
		tournament.Description = &value
	}
	return tournament, nil
}

func check(document map[string]any, err error) (map[string]any, error) {
	if err != nil {
		return nil, err
	}
	for _, key := range []string{"error", "errorCode", "errorMessage"} {
		if document[key] != nil {
			return nil, &CensusError{Document: document}
		}
	}
	return document, nil
}

func firstRecord(document map[string]any, key string) (map[string]any, error) {
	rows, ok := document[key].([]any)
	if ok && len(rows) == 0 {
		return nil, nil
	}
	if ok {
		if record, ok := rows[0].(map[string]any); ok {
			return record, nil
		}
	}
	return nil, fmt.Errorf("Census returned an invalid %s", key)
}

func child(record map[string]any, parent string, key string) any {
	object, _ := record[parent].(map[string]any)
	return object[key]
}

func numberText(value any) string {
	switch typed := value.(type) {
	case string:
		return typed
	case json.Number:
		return typed.String()
	default:
		return ""
	}
}
