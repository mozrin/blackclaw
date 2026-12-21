<?php

declare(strict_types=1);

namespace Blackclaw\Census\Read\CensusError;

use Blackclaw\Census\Read\JsonObject\JsonObject;
use RuntimeException;

/**
 * Report an error returned in a successful Census HTTP response.
 */

final class CensusError extends RuntimeException
{
    public function __construct(public readonly JsonObject $response)
    {
        $message = $response->get('errorMessage') ?? $response->get('error');
        parent::__construct(is_string($message) ? $message : 'Census reported an error.');
    }
}
