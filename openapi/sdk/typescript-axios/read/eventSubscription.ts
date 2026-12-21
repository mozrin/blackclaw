import { isSafeNumber, LosslessNumber, parse } from "lossless-json";

import { CensusDocument } from "./censusClient";

export interface EventFilter {
    readonly environment?: string;
    readonly characters?: readonly string[];
    readonly worlds?: readonly string[];
    readonly eventNames?: readonly string[];
    readonly matchBoth?: boolean;
}

/** Prepare a scoped PlanetSide event subscription or connect directly. */
export class EventSubscription {
    readonly url: string;
    readonly message: string;

    constructor(serviceId: string, filter: EventFilter) {
        const { characters = [], worlds = [], eventNames = ["all"], matchBoth = false, environment = "ps2" } = filter;
        if (characters.length === 0 && worlds.length === 0) {
            throw new TypeError("Select a character or world for the Census subscription");
        }
        const url = new URL("@CENSUS_EVENT_ENDPOINT@");
        url.searchParams.set("environment", environment);
        url.searchParams.set("service-id", "s:" + serviceId);
        this.url = url.toString();
        this.message = JSON.stringify({
            service: "@CENSUS_EVENT_SERVICE@",
            action: "@CENSUS_EVENT_ACTION@",
            characters,
            worlds,
            eventNames,
            logicalAndCharactersWithWorlds: matchBoth,
        });
    }

    connect(onMessage: (message: CensusDocument) => void): WebSocket {
        const socket = new WebSocket(this.url);
        socket.addEventListener("open", () => socket.send(this.message), { once: true });
        socket.addEventListener("message", event => onMessage(EventSubscription.decode(event.data)));
        return socket;
    }

    static decode(frame: string): CensusDocument {
        const value: unknown = parse(frame, undefined, text => isSafeNumber(text) ? Number(text) : new LosslessNumber(text));
        if (value === null || typeof value !== "object" || Array.isArray(value)) {
            throw new TypeError("A Census event frame must be a JSON object");
        }
        return value as CensusDocument;
    }
}
