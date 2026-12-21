//! PlanetSide 2 subscription framing for a caller-managed WebSocket.

use serde_json::{json, Value};
use url::Url;

#[derive(Debug, Default)]
pub struct EventFilter<'a> {
    pub environment: Option<&'a str>,
    pub characters: &'a [&'a str],
    pub worlds: &'a [&'a str],
    pub event_names: Option<&'a [&'a str]>,
    pub match_both: bool,
}

pub struct EventSubscription {
    pub url: Url,
    pub message: String,
}

impl EventSubscription {
    pub fn new(service_id: &str, filter: &EventFilter<'_>) -> Result<Self, &'static str> {
        if filter.characters.is_empty() && filter.worlds.is_empty() {
            return Err("select a character or world for the Census subscription");
        }
        let mut url = Url::parse("@CENSUS_EVENT_ENDPOINT@").map_err(|_| "invalid Census event endpoint")?;
        url.query_pairs_mut()
            .append_pair("environment", filter.environment.unwrap_or("ps2"))
            .append_pair("service-id", &format!("s:{service_id}"));
        let message = json!({
            "service": "@CENSUS_EVENT_SERVICE@",
            "action": "@CENSUS_EVENT_ACTION@",
            "characters": filter.characters,
            "worlds": filter.worlds,
            "eventNames": filter.event_names.unwrap_or(&["all"]),
            "logicalAndCharactersWithWorlds": filter.match_both
        }).to_string();
        Ok(Self { url, message })
    }

    pub fn decode(frame: &str) -> Result<serde_json::Map<String, Value>, serde_json::Error> {
        serde_json::from_str(frame)
    }
}
