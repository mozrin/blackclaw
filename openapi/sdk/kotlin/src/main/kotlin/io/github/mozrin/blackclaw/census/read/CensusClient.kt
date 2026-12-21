package io.github.mozrin.blackclaw.census.read

import com.google.gson.JsonElement
import com.google.gson.JsonObject
import io.github.mozrin.blackclaw.census.apis.PublicCensusApi

typealias CensusQuery = Map<String, List<String>>

object CensusNamespaces {
    const val EQ2 = "@CENSUS_NAMESPACE_EQ2@"
    const val PS2_PC = "@CENSUS_NAMESPACE_PS2_PC@"
    const val PS2_PLAYSTATION_US = "@CENSUS_NAMESPACE_PS2_PLAYSTATION_US@"
    const val PS2_PLAYSTATION_EU = "@CENSUS_NAMESPACE_PS2_PLAYSTATION_EU@"
    const val DCUO = "@CENSUS_NAMESPACE_DCUO@"
    const val MTGO = "@CENSUS_NAMESPACE_MTGO@"
}

class CensusError(document: JsonObject) : RuntimeException(
    document.get("errorMessage").text() ?: document.get("error").text() ?: "Census reported an error"
) {
    private val payload = document.deepCopy()
    val raw: JsonObject get() = payload.deepCopy()
}

class CensusCharacter(
    val id: String,
    val name: String?,
    val level: Long?,
    raw: JsonObject,
) {
    private val record = raw.deepCopy()
    val raw: JsonObject get() = record.deepCopy()
}

class CensusTournament(val id: String, val description: String?, raw: JsonObject) {
    private val record = raw.deepCopy()
    val raw: JsonObject get() = record.deepCopy()
}

/** Read public Census collections through a configured generated transport. */
class CensusClient(private val serviceId: String, private val api: PublicCensusApi = PublicCensusApi()) {
    fun discover(namespace: String): JsonObject = check(api.discoverCollections(serviceId, namespace))

    fun query(namespace: String, collection: String, filters: CensusQuery = emptyMap()): JsonObject =
        check(api.queryCollection(serviceId, namespace, collection, filters))

    fun lookup(namespace: String, collection: String, id: String, filters: CensusQuery = emptyMap()): JsonObject =
        check(api.lookupRecord(serviceId, namespace, collection, id, filters))

    fun count(namespace: String, collection: String, filters: CensusQuery = emptyMap()): Long? {
        val result = check(api.countCollection(serviceId, namespace, collection, filters))
        val count = result.get("count").text()?.toLongOrNull() ?: error("Census returned an invalid count")
        return count.takeIf { it >= 0 }
    }

    fun character(namespace: String, id: String): CensusCharacter? {
        val eq2 = namespace == CensusNamespaces.EQ2
        val response = if (eq2) {
            lookup(namespace, "character", id)
        } else {
            query(namespace, "character", mapOf("character_id" to listOf(id), "c:limit" to listOf("1")))
        }
        val raw = first(response, "character_list") ?: return null
        val level = when (namespace.substringBefore(':')) {
            "eq2" -> raw.get("type").field("level")
            "ps2", "ps2ps4us", "ps2ps4eu" -> raw.get("battle_rank").field("value")
            else -> raw.get("level")
        }
        val name = raw.get("name")
        val idKey = if (eq2) "id" else "character_id"
        return CensusCharacter(raw.get(idKey).text() ?: id, name.text() ?: name.field("first").text(), level.text()?.toLongOrNull(), raw)
    }

    fun tournament(id: String): CensusTournament? {
        val reply = query(CensusNamespaces.MTGO, "tournament_calendar", mapOf("tournamentid" to listOf(id), "c:limit" to listOf("1")))
        val raw = first(reply, "tournament_calendar_list") ?: return null
        return CensusTournament(raw.get("tournamentid").text() ?: id, raw.get("description").text(), raw)
    }
}

class Eq2Client(serviceId: String, api: PublicCensusApi = PublicCensusApi()) {
    private val census = CensusClient(serviceId, api)

    fun character(id: String): CensusCharacter? = census.character(CensusNamespaces.EQ2, id)
}

private fun JsonElement?.field(key: String): JsonElement? = (this as? JsonObject)?.get(key)

private fun JsonElement?.text(): String? =
    if (this != null && isJsonPrimitive) asString else null

private fun check(document: JsonObject): JsonObject {
    if (listOf("error", "errorCode", "errorMessage").any { document.get(it)?.isJsonNull == false }) {
        throw CensusError(document)
    }
    return document
}

private fun first(document: JsonObject, key: String): JsonObject? {
    val rows = document.getAsJsonArray(key) ?: error("Census returned an invalid $key")
    if (rows.isEmpty) {
        return null
    }
    return rows.first().asJsonObject
}
