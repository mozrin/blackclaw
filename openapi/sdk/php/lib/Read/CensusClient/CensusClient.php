<?php

declare(strict_types=1);

namespace Blackclaw\Census\Read\CensusClient;

use Blackclaw\Census\Api\PublicCensusApi;
use Blackclaw\Census\Configuration;
use Blackclaw\Census\Read\CensusError\CensusError;
use Blackclaw\Census\Read\Character\Character;
use Blackclaw\Census\Read\JsonObject\JsonObject;
use Blackclaw\Census\Read\Tournament\Tournament;
use GuzzleHttp\Client;
use GuzzleHttp\ClientInterface;
use GuzzleHttp\Exception\RequestException;
use GuzzleHttp\Psr7\Query;
use Psr\Http\Message\RequestInterface;
use stdClass;
use UnexpectedValueException;

/**
 * Read arbitrary Census collections using generated OpenAPI requests.
 */

final readonly class CensusClient
{
    public const EQ2 = '@CENSUS_NAMESPACE_EQ2@';
    public const PS2_PC = '@CENSUS_NAMESPACE_PS2_PC@';
    public const PS2_PLAYSTATION_US = '@CENSUS_NAMESPACE_PS2_PLAYSTATION_US@';
    public const PS2_PLAYSTATION_EU = '@CENSUS_NAMESPACE_PS2_PLAYSTATION_EU@';
    public const DCUO = '@CENSUS_NAMESPACE_DCUO@';
    public const MTGO = '@CENSUS_NAMESPACE_MTGO@';

    private PublicCensusApi $api;
    private ClientInterface $http;

    public function __construct(
        private string $serviceId,
        ?ClientInterface $http = null,
        ?Configuration $configuration = null,
    ) {
        $this->http = $http ?? new Client(['timeout' => 15]);
        $this->api = new PublicCensusApi($this->http, $configuration);
    }

    public function discover(string $namespace): JsonObject
    {
        return $this->read($this->api->discoverCollectionsRequest($this->serviceId, $namespace));
    }

    /**
     * Read records with arbitrary Census filters and options.
     *
     * @param array<string, string|list<string>> $query
     */

    public function query(string $namespace, string $collection, array $query = []): JsonObject
    {
        return $this->read($this->api->queryCollectionRequest($this->serviceId, $namespace, $collection), $query);
    }

    /**
     * Read by path identifier when the collection supports it.
     *
     * @param array<string, string|list<string>> $query
     */

    public function lookup(string $namespace, string $collection, string $id, array $query = []): JsonObject
    {
        return $this->read($this->api->lookupRecordRequest($this->serviceId, $namespace, $collection, $id), $query);
    }

    /**
     * Read a count, returning null for the upstream unsupported sentinel.
     *
     * @param array<string, string|list<string>> $query
     */

    public function count(string $namespace, string $collection, array $query = []): ?int
    {
        $request = $this->api->countCollectionRequest($this->serviceId, $namespace, $collection);
        $count = $this->read($request, $query)->get('count');
        if (!is_int($count)) {
            throw new UnexpectedValueException('Census returned an invalid count.');
        }
        return $count < 0 ? null : $count;
    }

    public function character(string $namespace, string $id): ?Character
    {
        $isEq2 = $namespace === self::EQ2;
        $isPlanetSide = in_array(explode(':', $namespace, 2)[0], ['ps2', 'ps2ps4us', 'ps2ps4eu'], true);
        $reply = $isEq2
            ? $this->lookup($namespace, 'character', $id)
            : $this->query($namespace, 'character', ['character_id' => $id, 'c:limit' => '1']);
        $record = $this->firstRecord($reply, 'character_list');
        if ($record === null) {
            return null;
        }

        $name = $record->get('name');
        $rank = $record->get('battle_rank');
        $type = $record->get('type');
        $level = $isEq2 ? ($type instanceof JsonObject ? $type->level : null) : $record->level;
        if ($isPlanetSide) {
            $level = $rank instanceof JsonObject ? $rank->value : null;
        }
        return new Character(
            id: (string) ($record->get($isEq2 ? 'id' : 'character_id') ?? $id),
            name: is_string($name) ? $name : ($name instanceof JsonObject && is_string($name->first) ? $name->first : null),
            level: is_int($level) || (is_string($level) && preg_match('/^\d+$/D', $level)) ? (int) $level : null,
            raw: $record,
        );
    }

    public function tournament(string $id, string $namespace = self::MTGO): ?Tournament
    {
        $reply = $this->query($namespace, 'tournament_calendar', ['tournamentid' => $id, 'c:limit' => '1']);
        $record = $this->firstRecord($reply, 'tournament_calendar_list');
        if ($record === null) {
            return null;
        }
        return new Tournament(
            id: (string) ($record->tournamentid ?? $id),
            description: is_string($record->description) ? $record->description : null,
            raw: $record,
        );
    }

    private function firstRecord(JsonObject $reply, string $listName): ?JsonObject
    {
        $rows = $reply->get($listName);
        if (!is_array($rows) || ($rows !== [] && !(($rows[0] ?? null) instanceof JsonObject))) {
            throw new UnexpectedValueException("Census returned an invalid {$listName}.");
        }
        return $rows[0] ?? null;
    }

    /**
     * Send the generated request and preserve the upstream JSON document.
     *
     * @param array<string, string|list<string>> $query
     */

    private function read(RequestInterface $request, array $query = []): JsonObject
    {
        if ($query !== []) {
            $request = $request->withUri($request->getUri()->withQuery(Query::build($query)));
        }
        $response = $this->http->send($request);
        if ($response->getStatusCode() < 200 || $response->getStatusCode() >= 300) {
            throw RequestException::create($request, $response);
        }
        $value = json_decode((string) $response->getBody(), false, 512, JSON_THROW_ON_ERROR | JSON_BIGINT_AS_STRING);
        if (!$value instanceof stdClass) {
            throw new UnexpectedValueException('Census returned a JSON value instead of an object.');
        }
        $document = new JsonObject($value);
        foreach (['error', 'errorCode', 'errorMessage'] as $field) {
            if ($document->get($field) !== null) {
                throw new CensusError($document);
            }
        }
        return $document;
    }
}
