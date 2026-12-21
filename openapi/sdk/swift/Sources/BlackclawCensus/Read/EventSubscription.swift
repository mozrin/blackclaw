import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct EventSubscription: Sendable {
    public let url: URL
    public let message: String

    public init(
        serviceID: String,
        environment: String = "ps2",
        characters: [String] = [],
        worlds: [String] = [],
        eventNames: [String] = ["all"],
        matchBoth: Bool = false
    ) throws {
        guard !characters.isEmpty || !worlds.isEmpty else {
            throw CensusReadError.invalidResponse("Select a character or world for the Census subscription")
        }
        guard var endpoint = URLComponents(string: "@CENSUS_EVENT_ENDPOINT@") else {
            throw CensusReadError.invalidResponse("Invalid Census event endpoint")
        }
        endpoint.queryItems = [
            URLQueryItem(name: "environment", value: environment),
            URLQueryItem(name: "service-id", value: "s:" + serviceID),
        ]
        if let query = endpoint.percentEncodedQuery {
            endpoint.percentEncodedQuery = query.replacingOccurrences(of: "+", with: "%2B")
        }
        guard let url = endpoint.url else {
            throw CensusReadError.invalidResponse("Invalid Census subscription URL")
        }
        self.url = url
        let payload: CensusDocument = [
            "service": .string("@CENSUS_EVENT_SERVICE@"),
            "action": .string("@CENSUS_EVENT_ACTION@"),
            "characters": .array(characters.map(JSONValue.string)),
            "worlds": .array(worlds.map(JSONValue.string)),
            "eventNames": .array(eventNames.map(JSONValue.string)),
            "logicalAndCharactersWithWorlds": .bool(matchBoth),
        ]
        message = String(decoding: try JSONEncoder().encode(payload), as: UTF8.self)
    }

    public func connect(session: URLSession = .shared) async throws -> URLSessionWebSocketTask {
        let socket = session.webSocketTask(with: url)
        socket.resume()
        do {
            try await socket.send(.string(message))
            return socket
        } catch {
            socket.cancel(with: .goingAway, reason: nil)
            throw error
        }
    }

    public static func receive(_ socket: URLSessionWebSocketTask) async throws -> CensusDocument {
        switch try await socket.receive() {
        case .string(let text):
            return try decode(Data(text.utf8))
        case .data(let bytes):
            return try decode(bytes)
        @unknown default:
            throw CensusReadError.invalidResponse("Unsupported Census event frame")
        }
    }

    public static func decode(_ data: Data) throws -> CensusDocument {
        try JSONDecoder().decode(CensusDocument.self, from: data)
    }
}
