import io.github.mozrin.blackclaw.census.apis.PublicCensusApi
import io.github.mozrin.blackclaw.census.read.CensusClient
import io.github.mozrin.blackclaw.census.read.CensusNamespaces
import io.github.mozrin.blackclaw.census.read.Eq2Client
import io.github.mozrin.blackclaw.census.read.EventSubscription

fun main() {
    val serviceId = System.getenv("CENSUS_SERVICE_ID") ?: "example"
    val baseUrl = System.getenv("CENSUS_BASE_URL")
    val transport = if (baseUrl == null) { PublicCensusApi() } else { PublicCensusApi(baseUrl) }
    val census = CensusClient(serviceId, transport)
    val namespace = CensusNamespaces.PS2_PC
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
    val frame = System.getenv("CENSUS_EVENT_FIXTURE")
    if (frame != null) {
        println("Tournament: ${census.tournament("9007199254740993")?.description}")
        val subscription = EventSubscription(
            serviceId, characters = listOf("9007199254740997"), eventNames = listOf("PlayerLogin"),
        )
        check(subscription.message.contains("PlayerLogin"))
        val payload = EventSubscription.decode(frame).getAsJsonObject("payload")
        println("Event: ${payload.get("character_id").asString}")
    }
}
