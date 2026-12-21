//! Read-only Census lookups backed by the generated operations.

pub mod events;
use std::collections::HashMap;
use std::error::Error;
use std::fmt;

use serde_json::Value;

use crate::apis::{configuration::Configuration, public_census_api};

pub const EQ2: &str = "@CENSUS_NAMESPACE_EQ2@";
pub const PS2_PC: &str = "@CENSUS_NAMESPACE_PS2_PC@";
pub const PS2_PLAYSTATION_US: &str = "@CENSUS_NAMESPACE_PS2_PLAYSTATION_US@";
pub const PS2_PLAYSTATION_EU: &str = "@CENSUS_NAMESPACE_PS2_PLAYSTATION_EU@";
pub const DCUO: &str = "@CENSUS_NAMESPACE_DCUO@";
pub const MTGO: &str = "@CENSUS_NAMESPACE_MTGO@";

pub type Document = HashMap<String, Value>;
pub type Query<'a> = &'a [(&'a str, &'a str)];
type Failure = Box<dyn Error + Send + Sync>;

#[derive(Debug)]
pub struct CensusError {
    pub document: Document,
}

impl fmt::Display for CensusError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let message = self.document.get("errorMessage").or_else(|| self.document.get("error"));
        formatter.write_str(message.and_then(Value::as_str).unwrap_or("Census reported an error"))
    }
}

impl Error for CensusError {}

#[derive(Debug)]
pub struct Character {
    pub id: String,
    pub name: Option<String>,
    pub level: Option<u64>,
    pub raw: Value,
}

#[derive(Debug)]
pub struct Tournament {
    pub id: String,
    pub description: Option<String>,
    pub raw: Value,
}

pub struct CensusClient {
    service_id: String,
    configuration: Configuration,
}

impl CensusClient {
    pub fn new(service_id: &str, configuration: Configuration) -> Self {
        Self { service_id: service_id.into(), configuration }
    }

    pub async fn discover(&self, namespace: &str) -> Result<Document, Failure> {
        check(public_census_api::discover_collections(&self.configuration, &self.service_id, namespace).await?)
    }

    pub async fn query(&self, namespace: &str, collection: &str, filters: Query<'_>) -> Result<Document, Failure> {
        check(public_census_api::query_collection(
            &self.configuration, &self.service_id, namespace, collection, Some(filters),
        ).await?)
    }

    pub async fn lookup(
        &self,
        namespace: &str,
        collection: &str,
        id: &str,
        filters: Query<'_>,
    ) -> Result<Document, Failure> {
        check(public_census_api::lookup_record(
            &self.configuration, &self.service_id, namespace, collection, id, Some(filters),
        ).await?)
    }

    pub async fn count(&self, namespace: &str, collection: &str, filters: Query<'_>) -> Result<Option<u64>, Failure> {
        let reply = check(public_census_api::count_collection(
            &self.configuration, &self.service_id, namespace, collection, Some(filters),
        ).await?)?;
        let total = reply.get("count").and_then(Value::as_i64).ok_or("Census returned an invalid count")?;
        Ok(u64::try_from(total).ok())
    }

    pub async fn character(&self, namespace: &str, id: &str) -> Result<Option<Character>, Failure> {
        let reply = if namespace == EQ2 {
            self.lookup(namespace, "character", id, &[]).await?
        } else {
            self.query(namespace, "character", &[("character_id", id), ("c:limit", "1")]).await?
        };
        let Some(raw) = first(reply, "character_list")? else {
            return Ok(None);
        };
        let (id_key, level) = match namespace.split(':').next() {
            Some("eq2") => ("id", &raw["type"]["level"]),
            Some("ps2" | "ps2ps4us" | "ps2ps4eu") => ("character_id", &raw["battle_rank"]["value"]),
            _ => ("character_id", &raw["level"]),
        };
        let name = raw["name"].as_str().or_else(|| raw["name"]["first"].as_str());
        let level = level.as_u64().or_else(|| level.as_str().and_then(|v| v.parse().ok()));
        Ok(Some(Character {
            id: identifier(&raw[id_key]).unwrap_or_else(|| id.to_owned()),
            name: name.map(str::to_owned),
            level,
            raw,
        }))
    }

    pub async fn tournament(&self, id: &str) -> Result<Option<Tournament>, Failure> {
        let reply = self.query(MTGO, "tournament_calendar", &[("tournamentid", id), ("c:limit", "1")]).await?;
        Ok(first(reply, "tournament_calendar_list")?.map(|raw| Tournament {
            id: identifier(&raw["tournamentid"]).unwrap_or_else(|| id.to_owned()),
            description: raw["description"].as_str().map(str::to_owned),
            raw,
        }))
    }
}

pub struct Eq2Client(CensusClient);

impl Eq2Client {
    pub fn new(service_id: &str, configuration: Configuration) -> Self {
        Self(CensusClient::new(service_id, configuration))
    }

    pub async fn character(&self, id: &str) -> Result<Option<Character>, Failure> {
        self.0.character(EQ2, id).await
    }
}

fn check(document: Document) -> Result<Document, Failure> {
    if ["error", "errorCode", "errorMessage"].iter().any(|field| {
        document.get(*field).is_some_and(|item| !item.is_null())
    }) {
        return Err(Box::new(CensusError { document }));
    }
    Ok(document)
}

fn first(mut document: Document, key: &str) -> Result<Option<Value>, Failure> {
    match document.remove(key) {
        Some(Value::Array(records)) => match records.into_iter().next() {
            Some(record @ Value::Object(_)) => Ok(Some(record)),
            None => Ok(None),
            _ => Err(format!("Census returned an invalid record in {key}").into()),
        },
        _ => Err(format!("Census returned an invalid {key}").into()),
    }
}

fn identifier(value: &Value) -> Option<String> {
    match value {
        Value::Number(number) => Some(number.to_string()),
        Value::String(value) => Some(value.clone()),
        _ => None,
    }
}
