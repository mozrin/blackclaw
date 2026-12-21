<?php

declare(strict_types=1);

namespace Blackclaw\Census\Read\Character;

use Blackclaw\Census\Read\JsonObject\JsonObject;

/**
 * Expose common character properties and preserve its source record.
 */

final readonly class Character
{
    public function __construct(
        public string $id,
        public ?string $name,
        public ?int $level,
        public JsonObject $raw,
    ) {
    }
}
