<?php

declare(strict_types=1);

namespace Blackclaw\Census\Read\Eq2Client;

use Blackclaw\Census\Configuration;
use Blackclaw\Census\Read\CensusClient\CensusClient;
use Blackclaw\Census\Read\Character\Character;
use GuzzleHttp\ClientInterface;

/**
 * Read EverQuest II characters with an EQ2-specific client.
 */

final readonly class Eq2Client
{
    private CensusClient $census;

    public function __construct(
        string $serviceId,
        ?ClientInterface $http = null,
        ?Configuration $configuration = null,
    ) {
        $this->census = new CensusClient($serviceId, $http, $configuration);
    }

    public function character(string $id): ?Character
    {
        return $this->census->character(CensusClient::EQ2, $id);
    }
}
