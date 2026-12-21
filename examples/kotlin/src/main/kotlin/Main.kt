import io.github.mozrin.blackclaw.census.apis.PublicCensusApi
import io.github.mozrin.blackclaw.census.read.CensusClient
import io.github.mozrin.blackclaw.census.read.Eq2Client

fun main() {
    val serviceId = System.getenv("CENSUS_SERVICE_ID") ?: "example"
    val baseUrl = System.getenv("CENSUS_BASE_URL")
    val transport = if (baseUrl == null) { PublicCensusApi() } else { PublicCensusApi(baseUrl) }
    val census = CensusClient(serviceId, transport)
    val namespace = "ps2:v2"
    val inventory = census.discover(namespace)
    val collection = inventory.getAsJsonArray("datatype_list")
        .map { it.asJsonObject.get("name").asString }.first { it == "faction" }
    val reply = census.query(namespace, collection, mapOf("faction_id" to listOf("1"), "c:limit" to listOf("1")))
    println(reply.getAsJsonArray("${collection}_list")[0].asJsonObject.getAsJsonObject("name").get("en").asString)

    val eq2 = Eq2Client(serviceId, transport)
    val character = eq2.character(System.getenv("CENSUS_CHARACTER_ID") ?: "450971707027")
    if (character != null) {
        val world = character.raw.getAsJsonObject("locationdata")?.get("world")?.asString
        println("${character.id} ${character.name} ${character.level} $world")
    }
}
