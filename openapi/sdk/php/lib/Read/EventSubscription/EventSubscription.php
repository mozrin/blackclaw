<?php

declare(strict_types=1);

namespace Blackclaw\Census\Read\EventSubscription;

use Blackclaw\Census\Read\JsonObject\JsonObject;
use InvalidArgumentException;
use stdClass;
use UnexpectedValueException;

/**
 * Prepare a read-only PlanetSide 2 WebSocket subscription and decode its frames.
 */

final readonly class EventSubscription
{
    public string $url;
    public string $message;

    /**
     * Encode an event filter for an application-managed WebSocket.
     *
     * @param list<string> $characters
     * @param list<string> $worlds
     * @param list<string> $eventNames
     */

    public function __construct(
        string $serviceId,
        string $environment = 'ps2',
        array $characters = [],
        array $worlds = [],
        array $eventNames = ['all'],
        bool $matchBoth = false,
    ) {
        if ($characters === [] && $worlds === []) {
            throw new InvalidArgumentException('Select a character or world for the Census subscription.');
        }
        $query = http_build_query(['environment' => $environment, 'service-id' => 's:' . $serviceId], '', '&', PHP_QUERY_RFC3986);
        $this->url = '@CENSUS_EVENT_ENDPOINT@?' . $query;
        $this->message = json_encode([
            'service' => '@CENSUS_EVENT_SERVICE@',
            'action' => '@CENSUS_EVENT_ACTION@',
            'characters' => $characters,
            'worlds' => $worlds,
            'eventNames' => $eventNames,
            'logicalAndCharactersWithWorlds' => $matchBoth,
        ], JSON_THROW_ON_ERROR);
    }

    public static function decode(string $frame): JsonObject
    {
        $value = json_decode($frame, false, 512, JSON_THROW_ON_ERROR | JSON_BIGINT_AS_STRING);
        if (!$value instanceof stdClass) {
            throw new UnexpectedValueException('A Census event frame must be a JSON object.');
        }
        return new JsonObject($value);
    }
}
