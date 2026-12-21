import client from "../../packages/typescript-axios/dist/index.js";

const options = {
    serviceId: process.env.CENSUS_SERVICE_ID ?? "example",
    basePath: process.env.CENSUS_BASE_URL,
};
const census = new client.CensusClient(options);
const namespace = client.CensusNamespaces.ps2Pc;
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

const frame = process.env.CENSUS_EVENT_FIXTURE;
if (frame) {
    console.log(`Tournament: ${(await census.tournament("9007199254740993"))?.description}`);
    const subscription = new client.EventSubscription(options.serviceId, {
        characters: ["9007199254740997"],
        eventNames: ["PlayerLogin"],
    });
    if (!subscription.message.includes("PlayerLogin")) {
        throw new Error("Census subscription did not include the requested event");
    }
    const payload = client.EventSubscription.decode(frame).payload as client.CensusDocument;
    console.log(`Event: ${payload.character_id}`);
}
