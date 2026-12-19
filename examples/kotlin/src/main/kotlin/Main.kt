import io.github.mozrin.blackclaw.census.apis.CensusApi
import okhttp3.OkHttpClient
import java.util.concurrent.TimeUnit
import kotlin.system.exitProcess

fun main() {
    val serviceId = System.getenv("CENSUS_SERVICE_ID") ?: "example"
    val http = OkHttpClient.Builder().callTimeout(15, TimeUnit.SECONDS).build()
    val api = CensusApi(client = http)
    val collection = "faction"
    val filters = mapOf("faction_id" to "1")

    try {
        val inventory = api.listCollections(serviceId, CensusApi.NamespaceListCollections.ps2ColonV2)
        check(inventory.datatypeList.orEmpty().any { it.name == collection })

        val records = api.getRecords(
            serviceId = serviceId,
            namespace = CensusApi.NamespaceGetRecords.ps2ColonV2,
            collection = collection,
            filters = filters,
            cLimit = 1,
            cShow = "faction_id,name",
        )
        val rows = records["faction_list"] as? List<*>
        val faction = rows?.singleOrNull() as? Map<*, *>
        check(faction?.get("faction_id") == "1")

        val count = api.countRecords(serviceId, CensusApi.NamespaceCountRecords.ps2ColonV2, collection, filters)
        check(count.count == 1L)
        println(faction)
    } catch (error: Exception) {
        System.err.println("Census example failed (${error.javaClass.simpleName}).")
        exitProcess(1)
    }
}
