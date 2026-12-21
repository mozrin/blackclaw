import client from "../../packages/typescript-axios/dist/index.js";

const options = {
    serviceId: process.env.CENSUS_SERVICE_ID ?? "example",
    basePath: process.env.CENSUS_BASE_URL,
};
const census = new client.CensusClient(options);
const namespace = "ps2:v2";
const inventory = await census.discover(namespace);
const entries = inventory.datatype_list as readonly client.CensusDocument[];
const collection = entries.find(entry => entry.name === "faction")?.name as string;
const document = await census.query(namespace, collection, { faction_id: "1", "c:limit": "1" });
const rows = document[`${collection}_list`] as readonly client.CensusDocument[];
console.log((rows[0].name as client.CensusDocument).en);

const eq2 = new client.Eq2Client(options);
const character = await eq2.character(process.env.CENSUS_CHARACTER_ID ?? "450971707027");
if (character !== null) {
    console.log(character.id, character.name, character.level, (character.raw.locationdata as client.CensusDocument | undefined)?.world);
}
