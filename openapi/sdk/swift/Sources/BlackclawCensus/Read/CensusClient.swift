import Foundation

public typealias CensusDocument = [String: JSONValue]
public typealias CensusQuery = [(key: String, value: String)]

public enum CensusNamespaces {
    public static let eq2 = "@CENSUS_NAMESPACE_EQ2@"
    public static let ps2PC = "@CENSUS_NAMESPACE_PS2_PC@"
    public static let ps2PlayStationUS = "@CENSUS_NAMESPACE_PS2_PLAYSTATION_US@"
    public static let ps2PlayStationEU = "@CENSUS_NAMESPACE_PS2_PLAYSTATION_EU@"
    public static let dcuo = "@CENSUS_NAMESPACE_DCUO@"
    public static let mtgo = "@CENSUS_NAMESPACE_MTGO@"
}

public enum CensusReadError: Error {
    case census(CensusDocument)
    case invalidResponse(String)
}

public struct CensusCharacter: Sendable {
    public let id: String
    public let name: String?
    public let level: Int?
    public let raw: CensusDocument
}

public struct CensusTournament: Sendable {
    public let id: String
    public let description: String?
    public let raw: CensusDocument
}

public struct CensusClient: Sendable {
    private let serviceID: String
    private let configuration: BlackclawCensusAPIConfiguration

    public init(serviceID: String, configuration: BlackclawCensusAPIConfiguration = .shared) {
        self.serviceID = serviceID
        self.configuration = configuration
    }

    public func discover(_ namespace: String) async throws -> CensusDocument {
        try check(await PublicCensusAPI.discoverCollections(
            serviceId: serviceID, namespace: namespace, apiConfiguration: configuration
        ))
    }

    public func query(_ namespace: String, _ collection: String, filters: CensusQuery = []) async throws -> CensusDocument {
        try check(await PublicCensusAPI.queryCollection(
            serviceId: serviceID, namespace: namespace, collection: collection,
            query: filters, apiConfiguration: configuration
        ))
    }

    public func lookup(
        _ namespace: String,
        _ collection: String,
        id: String,
        filters: CensusQuery = []
    ) async throws -> CensusDocument {
        try check(await PublicCensusAPI.lookupRecord(
            serviceId: serviceID, namespace: namespace, collection: collection,
            identifier: id, query: filters, apiConfiguration: configuration
        ))
    }

    public func count(_ namespace: String, _ collection: String, filters: CensusQuery = []) async throws -> Int? {
        let result = try check(await PublicCensusAPI.countCollection(
            serviceId: serviceID, namespace: namespace, collection: collection,
            query: filters, apiConfiguration: configuration
        ))
        guard let value = text(result["count"]).flatMap(Int.init) else {
            throw CensusReadError.invalidResponse("Invalid Census count")
        }
        return value < 0 ? nil : value
    }

    public func character(_ id: String, namespace: String) async throws -> CensusCharacter? {
        let eq2 = namespace == CensusNamespaces.eq2
        let response: CensusDocument
        if eq2 {
            response = try await lookup(namespace, "character", id: id)
        } else {
            response = try await query(namespace, "character", filters: [("character_id", id), ("c:limit", "1")])
        }
        guard let raw = try first(response, "character_list") else {
            return nil
        }
        let level: JSONValue?
        switch namespace.split(separator: ":").first {
        case "eq2": level = field(raw["type"], "level")
        case "ps2", "ps2ps4us", "ps2ps4eu": level = field(raw["battle_rank"], "value")
        default: level = raw["level"]
        }
        return CensusCharacter(
            id: text(raw[eq2 ? "id" : "character_id"]) ?? id,
            name: text(raw["name"]) ?? text(field(raw["name"], "first")),
            level: text(level).flatMap(Int.init),
            raw: raw
        )
    }

    public func tournament(_ id: String) async throws -> CensusTournament? {
        let result = try await query(CensusNamespaces.mtgo, "tournament_calendar", filters: [("tournamentid", id), ("c:limit", "1")])
        guard let raw = try first(result, "tournament_calendar_list") else {
            return nil
        }
        return CensusTournament(id: text(raw["tournamentid"]) ?? id, description: text(raw["description"]), raw: raw)
    }
}

public struct EQ2Client: Sendable {
    private let census: CensusClient

    public init(serviceID: String, configuration: BlackclawCensusAPIConfiguration = .shared) {
        census = CensusClient(serviceID: serviceID, configuration: configuration)
    }

    public func character(_ id: String) async throws -> CensusCharacter? {
        try await census.character(id, namespace: CensusNamespaces.eq2)
    }
}

private func check(_ document: CensusDocument) throws -> CensusDocument {
    for key in ["error", "errorCode", "errorMessage"] {
        if let value = document[key], value != .null {
            throw CensusReadError.census(document)
        }
    }
    return document
}

private func first(_ document: CensusDocument, _ key: String) throws -> CensusDocument? {
    guard case .array(let rows) = document[key] else {
        throw CensusReadError.invalidResponse(key)
    }
    guard let record = rows.first else { return nil }
    guard case .dictionary(let fields) = record else {
        throw CensusReadError.invalidResponse(key)
    }
    return fields
}

private func field(_ value: JSONValue?, _ key: String) -> JSONValue? {
    guard case .dictionary(let fields) = value else { return nil }
    return fields[key]
}

private func text(_ value: JSONValue?) -> String? {
    switch value {
    case .string(let value): return value
    case .int(let value): return String(value)
    default: return nil
    }
}
