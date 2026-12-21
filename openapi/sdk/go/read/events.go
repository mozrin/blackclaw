package read

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"net/url"
)

type EventFilter struct {
	Environment string
	Characters  []string
	Worlds      []string
	EventNames  []string
	MatchBoth   bool
}

// EventSubscription contains what a WebSocket needs to subscribe to Census events.
type EventSubscription struct {
	URL     string
	Message []byte
}

func NewEventSubscription(serviceID string, filter EventFilter) (EventSubscription, error) {
	if len(filter.Characters) == 0 && len(filter.Worlds) == 0 {
		return EventSubscription{}, errors.New("select a character or world for the Census subscription")
	}
	if filter.Environment == "" {
		filter.Environment = "ps2"
	}
	if filter.EventNames == nil {
		filter.EventNames = []string{"all"}
	}
	endpoint := "@CENSUS_EVENT_ENDPOINT@?" + url.Values{
		"environment": {filter.Environment},
		"service-id":  {"s:" + serviceID},
	}.Encode()
	frame, err := json.Marshal(map[string]any{
		"service": "@CENSUS_EVENT_SERVICE@", "action": "@CENSUS_EVENT_ACTION@",
		"characters": append([]string{}, filter.Characters...), "worlds": append([]string{}, filter.Worlds...),
		"eventNames": filter.EventNames, "logicalAndCharactersWithWorlds": filter.MatchBoth,
	})
	return EventSubscription{URL: endpoint, Message: frame}, err
}

// DecodeEvent preserves status frames, event payloads and exact JSON numbers.
func DecodeEvent(frame []byte) (map[string]any, error) {
	var document map[string]any
	decoder := json.NewDecoder(bytes.NewReader(frame))
	decoder.UseNumber()
	if err := decoder.Decode(&document); err != nil {
		return nil, err
	}
	if document == nil || len(bytes.TrimSpace(frame[decoder.InputOffset():])) > 0 {
		return nil, fmt.Errorf("a Census event frame must be one JSON object")
	}
	return document, nil
}
