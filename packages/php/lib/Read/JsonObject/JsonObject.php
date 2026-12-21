<?php

declare(strict_types=1);

namespace Blackclaw\Census\Read\JsonObject;

use JsonSerializable;
use stdClass;

/**
 * Preserve the shape of a Census JSON object in a read-only snapshot.
 */

final readonly class JsonObject implements JsonSerializable
{
    private array $fields;

    /**
     * Transform nested objects into read-only snapshots.
     */

    public function __construct(stdClass $document)
    {
        $this->fields = array_map(self::snapshot(...), get_object_vars($document));
    }

    public function has(string $name): bool
    {
        return array_key_exists($name, $this->fields);
    }

    public function get(string $name): mixed
    {
        return $this->fields[$name] ?? null;
    }

    public function __get(string $name): mixed
    {
        return $this->get($name);
    }

    public function __isset(string $name): bool
    {
        return isset($this->fields[$name]);
    }

    public function jsonSerialize(): object
    {
        return (object) $this->fields;
    }

    private static function snapshot(mixed $value): mixed
    {
        if ($value instanceof stdClass) {
            return new self($value);
        }
        if (is_array($value)) {
            return array_map(self::snapshot(...), $value);
        }
        return $value;
    }
}
