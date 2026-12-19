use blackclaw_census::apis::{census_api, configuration::Configuration};
use serde_json::Value;
use std::{collections::HashMap, env, process::ExitCode, time::Duration};

#[tokio::main(flavor = "current_thread")]
async fn main() -> ExitCode {
    let service_id = env::var("CENSUS_SERVICE_ID").unwrap_or_else(|_| "example".to_owned());
    match tokio::time::timeout(Duration::from_secs(30), run(&service_id)).await {
        Ok(Ok(())) => ExitCode::SUCCESS,
        Ok(Err(message)) => {
            eprintln!("{message}");
            ExitCode::FAILURE
        }
        Err(_) => {
            eprintln!("Census requests timed out.");
            ExitCode::FAILURE
        }
    }
}

async fn run(service_id: &str) -> Result<(), &'static str> {
    let client = Configuration::new();
    let namespace = "ps2:v2";
    let collection = "faction";
    let filters = HashMap::from([("faction_id".to_owned(), "1".to_owned())]);

    let inventory = census_api::list_collections(&client, service_id, namespace)
        .await
        .map_err(|_| "Census collection lookup failed.")?;
    if !inventory.datatype_list.unwrap_or_default().iter().any(|entry| entry.name == collection) {
        return Err("The faction collection is unavailable.");
    }

    let records = census_api::get_records(
        &client, service_id, namespace, collection, Some(filters.clone()),
        Some(1), None, Some("faction_id,name"), None, None,
    )
    .await
    .map_err(|_| "Census record lookup failed.")?;
    let rows = records.get("faction_list").and_then(Value::as_array)
        .ok_or("The Census response has no faction list.")?;
    if rows.len() != 1 || rows[0]["faction_id"].as_str() != Some("1") {
        return Err("Census did not return the requested faction.");
    }

    let count = census_api::count_records(&client, service_id, namespace, collection, Some(filters))
        .await
        .map_err(|_| "Census count request failed.")?;
    if count.count != Some(1) {
        return Err("Census did not return the expected count.");
    }

    println!("{}", serde_json::to_string_pretty(&rows[0]).map_err(|_| "Could not print the faction.")?);
    Ok(())
}
