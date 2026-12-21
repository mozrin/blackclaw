package io.github.mozrin.blackclaw.census.read

import com.google.gson.JsonObject
import com.google.gson.JsonParser
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import java.net.URLEncoder

class EventSubscription(
    serviceId: String,
    environment: String = "ps2",
    characters: List<String> = emptyList(),
    worlds: List<String> = emptyList(),
    eventNames: List<String> = listOf("all"),
    matchBoth: Boolean = false,
) {
    val url = "@CENSUS_EVENT_ENDPOINT@?environment=${encode(environment)}&service-id=${encode("s:$serviceId")}"

    val message: String

    init {
        require(characters.isNotEmpty() || worlds.isNotEmpty()) {
            "Select a character or world for the Census subscription"
        }
        val json = com.google.gson.Gson()
        message = json.toJson(
            mapOf(
                "service" to "@CENSUS_EVENT_SERVICE@",
                "action" to "@CENSUS_EVENT_ACTION@",
                "characters" to characters,
                "worlds" to worlds,
                "eventNames" to eventNames,
                "logicalAndCharactersWithWorlds" to matchBoth,
            )
        )
    }

    fun connect(client: OkHttpClient, onMessage: (JsonObject) -> Unit, onError: (Throwable) -> Unit): WebSocket =
        client.newWebSocket(Request.Builder().url(url).build(), object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: Response) {
                if (!webSocket.send(message)) {
                    onError(IllegalStateException("Could not send the Census subscription"))
                }
            }

            override fun onMessage(webSocket: WebSocket, text: String) {
                val frame = try {
                    decode(text)
                } catch (error: IllegalArgumentException) {
                    onError(error)
                    return
                } catch (error: com.google.gson.JsonParseException) {
                    onError(error)
                    return
                }
                onMessage(frame)
            }

            override fun onFailure(webSocket: WebSocket, error: Throwable, response: Response?) {
                onError(error)
            }
        })

    companion object {
        fun decode(frame: String): JsonObject {
            val value = JsonParser.parseString(frame)
            require(value.isJsonObject) { "A Census event frame must be a JSON object" }
            return value.asJsonObject
        }

        private fun encode(value: String): String = URLEncoder.encode(value, "UTF-8")
    }
}
