import BlackclawCensus
import Foundation

@main
struct Example {
    static func main() async throws {
        let env = ProcessInfo.processInfo.environment
        let serviceID = env["CENSUS_SERVICE_ID"] ?? "example"
        let configuration = BlackclawCensusAPIConfiguration(
            basePath: env["CENSUS_BASE_URL"] ?? "https://census.daybreakgames.com"
        )
        let census = CensusClient(serviceID: serviceID, configuration: configuration)
        let namespace = "ps2:v2"
        let inventory = try await census.discover(namespace)
        guard case .array(let entries) = inventory["datatype_list"],
              let collection = entries.compactMap({ entry -> String? in
                  guard case .dictionary(let fields) = entry, case .string(let name) = fields["name"] else {
                      return nil
                  }
                  return name
              }).first(where: { $0 == "faction" }) else {
            throw CensusReadError.invalidResponse("Faction collection unavailable")
        }
        let reply = try await census.query(namespace, collection, filters: [("faction_id", "1"), ("c:limit", "1")])
        if case .array(let rows) = reply[collection + "_list"],
           case .dictionary(let record) = rows.first,
           case .dictionary(let names) = record["name"],
           case .string(let name) = names["en"] {
            print(name)
        }

        let eq2 = EQ2Client(serviceID: serviceID, configuration: configuration)
        let character = try await eq2.character(env["CENSUS_CHARACTER_ID"] ?? "450971707027")
        if let character {
            print(character.id, character.name ?? "", character.level.map(String.init) ?? "", character.raw["locationdata"] ?? .null)
        }
    }
}
