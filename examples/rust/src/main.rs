use blackclaw_census::{
    apis::configuration::Configuration,
    read::{events::{EventFilter, EventSubscription}, CensusClient, Eq2Client, PS2_PC},
};
use std::{env, error::Error};

#[tokio::main(flavor = "current_thread")]
async fn main() -> Result<(), Box<dyn Error + Send + Sync>> {
    let service_id = env::var("CENSUS_SERVICE_ID").unwrap_or_else(|_| "example".into());
    let mut configuration = Configuration::new();
    if let Ok(base_url) = env::var("CENSUS_BASE_URL") {
        configuration.base_path = base_url;
    }
    let census = CensusClient::new(&service_id, configuration.clone());
    let namespace = PS2_PC;
    let inventory = census.discover(namespace).await?;
    let collection = inventory["datatype_list"].as_array()
        .and_then(|entries| entries.iter().find_map(|entry| entry["name"].as_str().filter(|name| *name == "faction")))
        .ok_or("Census did not advertise the faction collection")?;
    let document = census.query(namespace, collection, &[("faction_id", "1"), ("c:limit", "1")]).await?;
    println!("{}", document[&format!("{collection}_list")][0]["name"]["en"]);

    let eq2 = Eq2Client::new(&service_id, configuration);
    let id = env::var("CENSUS_CHARACTER_ID").unwrap_or_else(|_| "450971707027".into());
    if let Some(character) = eq2.character(&id).await? {
        println!("{} {} {:?} {}", character.id, character.name.as_deref().unwrap_or(""), character.level, character.raw["locationdata"]["world"]);
    }
    if let Ok(frame) = env::var("CENSUS_EVENT_FIXTURE") {
        if let Some(tournament) = census.tournament("9007199254740993").await? {
            println!("Tournament: {}", tournament.description.as_deref().unwrap_or(""));
        }
        let subscription = EventSubscription::new(&service_id, &EventFilter {
            characters: &["9007199254740997"],
            event_names: Some(&["PlayerLogin"]),
            ..Default::default()
        })?;
        if !subscription.message.contains("PlayerLogin") {
            return Err("Census subscription did not include the requested event".into());
        }
        let event = EventSubscription::decode(&frame)?;
        println!("Event: {}", event["payload"]["character_id"]);
    }
    Ok(())
}
