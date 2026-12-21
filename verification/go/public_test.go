package verification

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"testing"

	census "github.com/mozrin/blackclaw/packages/go"
)

func TestPublicCensus(t *testing.T) {
	rawFixtures, err := os.ReadFile("../census-fixtures.json")
	if err != nil {
		t.Fatal(err)
	}
	var documents map[string]json.RawMessage
	if err := json.Unmarshal(rawFixtures, &documents); err != nil {
		t.Fatal(err)
	}

	server := httptest.NewServer(http.HandlerFunc(func(response http.ResponseWriter, request *http.Request) {
		response.Header().Set("Content-Type", "application/json")
		switch request.URL.Path {
		case "/s:example/json/get/future:v3/":
			response.Write(documents["inventory"])
		case "/s:example/json/get/future:v3/future.collection/":
			query := request.URL.Query()
			if query.Get("c:join") != "parent^list:1" ||
				query.Get("c:resolve") != "parent" ||
				query.Get("name") != "A+B & C" ||
				query.Get("c:start") != "1" ||
				query.Get("c:limit") != "1" ||
				query.Get("c:show") != "id,children" ||
				query.Get("c:sort") != "id:-1" ||
				query.Has("query") {
				response.WriteHeader(http.StatusBadRequest)
				return
			}
			response.Write(documents["collection"])
		case "/s:example/json/count/future:v3/map/":
			response.Write(documents["unsupported_count"])
		case "/s:example/json/get/upstream-error/":
			response.Write(documents["census_error"])
		case "/s:example/json/get/unavailable/":
			response.WriteHeader(http.StatusServiceUnavailable)
			response.Write(documents["http_error"])
		case "/s:example/xml/get/ps2:v2/faction/1":
			response.Header().Set("Content-Type", "application/xml")
			response.Write([]byte(`<faction_list returned="1"/>`))
		default:
			response.WriteHeader(http.StatusNotFound)
		}
	}))
	defer server.Close()

	config := census.NewConfiguration()
	config.Servers[0].URL = server.URL
	client := census.NewAPIClient(config)
	ctx := context.Background()

	inventory, _, err := client.PublicCensusAPI.DiscoverCollections(ctx, "example", "future:v3").Execute()
	if err != nil {
		t.Fatal(err)
	}
	first := inventory["datatype_list"].([]any)[0].(map[string]any)
	if first["name"] != "future.collection" {
		t.Fatalf("unexpected collection: %#v", first)
	}

	document, _, err := client.PublicCensusAPI.QueryCollection(ctx, "example", "future:v3", "future.collection").
		Query(map[string]string{
			"name": "A+B & C", "c:start": "1", "c:limit": "1", "c:show": "id,children",
			"c:sort": "id:-1", "c:join": "parent^list:1", "c:resolve": "parent",
		}).Execute()
	if err != nil {
		t.Fatal(err)
	}
	record := document["future.collection_list"].([]any)[0].(map[string]any)
	if record["id"] != json.Number("9007199254740993") {
		t.Fatalf("identifier changed: %#v", record["id"])
	}
	if null, exists := record["optional"]; !exists || null != nil {
		t.Fatalf("explicit null changed: %#v", record)
	}
	if _, exists := record["absent"]; exists {
		t.Fatalf("absent field appeared: %#v", record)
	}
	children := record["children"].([]any)
	if children[0].(map[string]any)["id"] != json.Number("9007199254740997") {
		t.Fatalf("nested identifier changed: %#v", children)
	}

	count, _, err := client.PublicCensusAPI.CountCollection(ctx, "example", "future:v3", "map").Execute()
	if err != nil || count["count"] != json.Number("-1") {
		t.Fatalf("unsupported count changed: %#v %v", count, err)
	}
	upstream, _, err := client.PublicCensusAPI.DiscoverCollections(ctx, "example", "upstream-error").Execute()
	if err != nil || upstream["errorCode"] != "fixture_error" {
		t.Fatalf("Census error document changed: %#v %v", upstream, err)
	}
	_, response, err := client.PublicCensusAPI.DiscoverCollections(ctx, "example", "unavailable").Execute()
	if err == nil || response == nil || response.StatusCode != http.StatusServiceUnavailable {
		t.Fatalf("HTTP failure lost: %#v %v", response, err)
	}
	xml, _, err := client.CensusXMLAPI.LookupRecordXml(ctx, "example", "ps2:v2", "faction", "1").Execute()
	if err != nil || xml != `<faction_list returned="1"/>` {
		t.Fatalf("XML body changed: %q %v", xml, err)
	}
}
