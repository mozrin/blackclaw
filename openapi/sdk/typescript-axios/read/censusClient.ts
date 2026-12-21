import { isLosslessNumber, LosslessNumber } from "lossless-json";

import { PublicCensusApi } from "../api";
import { Configuration, ConfigurationParameters } from "../configuration";

export type CensusValue =
    | null
    | boolean
    | string
    | number
    | LosslessNumber
    | CensusDocument
    | readonly CensusValue[];

export interface CensusDocument {
    readonly [field: string]: CensusValue | undefined;
}

export type CensusQuery = Readonly<Record<string, string>> | URLSearchParams;

/** Stable namespaces. Pass a runtime string to query any other namespace. */
export const CensusNamespaces = Object.freeze({
    eq2: "@CENSUS_NAMESPACE_EQ2@",
    ps2Pc: "@CENSUS_NAMESPACE_PS2_PC@",
    ps2PlayStationUs: "@CENSUS_NAMESPACE_PS2_PLAYSTATION_US@",
    ps2PlayStationEu: "@CENSUS_NAMESPACE_PS2_PLAYSTATION_EU@",
    dcuo: "@CENSUS_NAMESPACE_DCUO@",
    mtgo: "@CENSUS_NAMESPACE_MTGO@",
});

export interface Character {
    readonly id: string;
    readonly name: string | null;
    readonly level: number | null;
    readonly raw: CensusDocument;
}

export interface Tournament {
    readonly id: string;
    readonly description: string | null;
    readonly raw: CensusDocument;
}

export class CensusError extends Error {
    constructor(readonly document: CensusDocument) {
        super(text(document.errorMessage ?? document.error) ?? "Census reported an error");
        this.name = "CensusError";
    }
}

export interface CensusClientOptions extends ConfigurationParameters {
    readonly serviceId: string;
}

/** Read public Census records with any runtime namespace or collection. */
export class CensusClient {
    private readonly serviceId: string;
    private readonly api: PublicCensusApi;

    constructor(options: CensusClientOptions) {
        this.serviceId = options.serviceId;
        this.api = new PublicCensusApi(new Configuration(options));
    }

    async discover(namespace: string): Promise<CensusDocument> {
        return document((await this.api.discoverCollections({ serviceId: this.serviceId, namespace })).data);
    }

    async query(namespace: string, collection: string, query?: CensusQuery): Promise<CensusDocument> {
        const result = await this.api.queryCollection(
            { serviceId: this.serviceId, namespace, collection },
            { params: query },
        );
        return document(result.data);
    }

    async lookup(namespace: string, collection: string, identifier: string, query?: CensusQuery): Promise<CensusDocument> {
        const result = await this.api.lookupRecord(
            { serviceId: this.serviceId, namespace, collection, identifier },
            { params: query },
        );
        return document(result.data);
    }

    async count(namespace: string, collection: string, query?: CensusQuery): Promise<number | LosslessNumber | null> {
        const result = await this.api.countCollection(
            { serviceId: this.serviceId, namespace, collection },
            { params: query },
        );
        const count = document(result.data).count;
        if (typeof count === "number" || isLosslessNumber(count)) {
            return count.toString().startsWith("-") ? null : count;
        }
        throw new TypeError("Census returned an invalid count");
    }

    async character(namespace: string, id: string): Promise<Character | null> {
        const reply = namespace === CensusNamespaces.eq2
            ? await this.lookup(namespace, "character", id)
            : await this.query(namespace, "character", { character_id: id, "c:limit": "1" });
        const raw = first(reply, "character_list");
        if (raw === null) {
            return null;
        }
        const isPlanetSide = ["ps2", "ps2ps4us", "ps2ps4eu"].indexOf(namespace.split(":")[0]) >= 0;
        const level = namespace === CensusNamespaces.eq2 ? nested(raw.type, "level")
            : isPlanetSide ? nested(raw.battle_rank, "value") : raw.level;
        const levelText = text(level);
        return Object.freeze({
            id: text(namespace === CensusNamespaces.eq2 ? raw.id : raw.character_id) ?? id,
            name: typeof raw.name === "string" ? raw.name : text(nested(raw.name, "first")),
            level: levelText !== null && /^\d+$/.test(levelText) ? Number(levelText) : null,
            raw,
        });
    }

    async tournament(id: string, namespace = CensusNamespaces.mtgo): Promise<Tournament | null> {
        const reply = await this.query(namespace, "tournament_calendar", { tournamentid: id, "c:limit": "1" });
        const raw = first(reply, "tournament_calendar_list");
        if (raw === null) {
            return null;
        }
        return Object.freeze({ id: text(raw.tournamentid) ?? id, description: text(raw.description), raw });
    }
}

export class Eq2Client {
    private readonly census: CensusClient;

    constructor(options: CensusClientOptions) {
        this.census = new CensusClient(options);
    }

    character(id: string): Promise<Character | null> {
        return this.census.character(CensusNamespaces.eq2, id);
    }
}

function text(value: CensusValue | undefined): string | null {
    if (typeof value === "string" || typeof value === "number" || isLosslessNumber(value)) {
        return value.toString();
    }
    return null;
}

function isDocument(value: unknown): value is CensusDocument {
    return value !== null && typeof value === "object" && !Array.isArray(value) && !isLosslessNumber(value);
}

function deepFreeze(value: unknown): void {
    if (value !== null && typeof value === "object" && !Object.isFrozen(value)) {
        const children = value as Record<string, unknown>;
        Object.keys(children).forEach(key => deepFreeze(children[key]));
        Object.freeze(value);
    }
}

function document(value: unknown): CensusDocument {
    if (!isDocument(value)) {
        throw new TypeError("Census returned a JSON value instead of an object");
    }
    deepFreeze(value);
    if ([value.error, value.errorCode, value.errorMessage].some(field => field !== null && field !== undefined)) {
        throw new CensusError(value);
    }
    return value;
}

function nested(value: CensusValue | undefined, field: string): CensusValue | undefined {
    return isDocument(value) ? value[field] : undefined;
}

function first(value: CensusDocument, field: string): CensusDocument | null {
    const rows = value[field];
    if (!Array.isArray(rows)) {
        throw new TypeError(`Census returned an invalid ${field}`);
    }
    if (rows.length === 0) {
        return null;
    }
    if (!isDocument(rows[0])) {
        throw new TypeError(`Census returned an invalid record in ${field}`);
    }
    return rows[0];
}
