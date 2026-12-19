import BlackclawCensus
import Foundation

enum ExampleError: Error {
    case missingCollection, unexpectedFaction, unexpectedCount
}

@main
struct Example {
    static func main() async {
        let serviceID = ProcessInfo.processInfo.environment["CENSUS_SERVICE_ID"] ?? "example"
        let collection = "faction"
        let filters = ["faction_id": "1"]

        do {
            let inventory = try await CensusAPI.listCollections(serviceId: serviceID, namespace: .ps2V2)
            guard inventory.datatypeList?.contains(where: { $0.name == collection }) == true else {
                throw ExampleError.missingCollection
            }

            let records = try await CensusAPI.getRecords(
                serviceId: serviceID, namespace: .ps2V2, collection: collection,
                filters: filters, cLimit: 1, cShow: "faction_id,name"
            )
            guard case let .array(rows)? = records["faction_list"],
                  rows.count == 1,
                  case let .dictionary(faction) = rows[0],
                  faction["faction_id"] == .string("1") else {
                throw ExampleError.unexpectedFaction
            }

            let count = try await CensusAPI.countRecords(
                serviceId: serviceID, namespace: .ps2V2, collection: collection, filters: filters
            )
            guard count.count == 1 else { throw ExampleError.unexpectedCount }

            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            print(String(decoding: try encoder.encode(faction), as: UTF8.self))
        } catch {
            FileHandle.standardError.write(Data("Census example failed (\(type(of: error))).\n".utf8))
            exit(1)
        }
    }
}
