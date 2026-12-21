<?php

declare(strict_types=1);

namespace Blackclaw\Census\Read\Tournament;

use Blackclaw\Census\Read\JsonObject\JsonObject;

/**
 * Expose the common fields of an immutable Magic Online calendar entry.
 */

final readonly class Tournament
{
    public function __construct(
        public string $id,
        public ?string $description,
        public JsonObject $raw,
    ) {
    }
}
