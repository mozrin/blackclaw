package main

import (
	"context"
	"fmt"
	"log"
	"net/url"
	"os"
	"time"

	census "github.com/mozrin/blackclaw/packages/go"
	"github.com/mozrin/blackclaw/packages/go/read"
)

func main() {
	serviceID := os.Getenv("CENSUS_SERVICE_ID")
	if serviceID == "" {
		serviceID = "example"
	}
	id := os.Getenv("CENSUS_CHARACTER_ID")
	if id == "" {
		id = "450971707027"
	}
	config := census.NewConfiguration()
	if baseURL := os.Getenv("CENSUS_BASE_URL"); baseURL != "" {
		config.Servers[0].URL = baseURL
	}
	client := read.NewClient(serviceID, census.NewAPIClient(config))
	ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
	defer cancel()
	const namespace = "ps2:v2"
	inventory, err := client.Discover(ctx, namespace)
	if err != nil {
		log.Fatal(err)
	}
	var collection string
	for _, row := range inventory["datatype_list"].([]any) {
		if entry := row.(map[string]any); entry["name"] == "faction" {
			collection = entry["name"].(string)
			break
		}
	}
	if collection == "" {
		log.Fatal("Census did not advertise the faction collection")
	}
	document, err := client.Query(ctx, namespace, collection, url.Values{"faction_id": {"1"}, "c:limit": {"1"}})
	if err != nil {
		log.Fatal(err)
	}
	rows := document[collection+"_list"].([]any)
	fmt.Println(rows[0].(map[string]any)["name"].(map[string]any)["en"])

	character, err := client.Character(ctx, "eq2", id)
	if err != nil {
		log.Fatal(err)
	}
	if character != nil && character.Name != nil && character.Level != nil {
		location, _ := character.Raw["locationdata"].(map[string]any)
		fmt.Println(character.ID, *character.Name, *character.Level, location["world"])
	}
}
