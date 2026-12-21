use blackclaw_census::{
    apis::configuration::Configuration,
    read::{CensusClient, Eq2Client},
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
    let namespace = "ps2:v2";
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
    Ok(())
}
