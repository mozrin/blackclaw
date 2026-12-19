package main

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"slices"
	"time"

	census "github.com/mozrin/blackclaw/packages/go"
)

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func run() error {
	serviceID := os.Getenv("CENSUS_SERVICE_ID")
	if serviceID == "" {
		serviceID = "example"
	}

	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	api := census.NewAPIClient(census.NewConfiguration()).CensusAPI
	namespace, collection := "ps2:v2", "faction"
	filters := map[string]string{"faction_id": "1"}

	inventory, _, err := api.ListCollections(ctx, serviceID, namespace).Execute()
	if err != nil {
		return fmt.Errorf("Census collection lookup failed")
	}
	if !slices.ContainsFunc(inventory.GetDatatypeList(), func(entry census.CollectionInfo) bool {
		return entry.Name == collection
	}) {
		return fmt.Errorf("the faction collection is unavailable")
	}

	records, _, err := api.GetRecords(ctx, serviceID, namespace, collection).
		Filters(filters).CLimit(1).CShow("faction_id,name").Execute()
	if err != nil {
		return fmt.Errorf("Census record lookup failed")
	}
	rows, ok := records["faction_list"].([]any)
	if !ok || len(rows) != 1 {
		return fmt.Errorf("the Census response has no matching faction")
	}
	faction, ok := rows[0].(map[string]any)
	if !ok || faction["faction_id"] != "1" {
		return fmt.Errorf("Census did not return the requested faction")
	}

	count, _, err := api.CountRecords(ctx, serviceID, namespace, collection).Filters(filters).Execute()
	if err != nil || count.GetCount() != 1 {
		return fmt.Errorf("Census did not return the expected count")
	}

	output := json.NewEncoder(os.Stdout)
	output.SetIndent("", "  ")
	return output.Encode(faction)
}
