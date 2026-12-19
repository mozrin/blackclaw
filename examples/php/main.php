<?php

declare(strict_types=1);

use Blackclaw\Census\Api\CensusApi;
use GuzzleHttp\Client;

require dirname(__DIR__, 2) . '/packages/php/vendor/autoload.php';

$serviceId = getenv('CENSUS_SERVICE_ID') ?: 'example';
$api = new CensusApi(new Client(['timeout' => 15]));
$namespace = 'ps2:v2';
$collection = 'faction';
$filters = ['faction_id' => '1'];

try {
    $inventory = $api->listCollections($serviceId, $namespace);
    $names = array_map(static fn ($entry) => $entry->getName(), $inventory->getDatatypeList() ?? []);
    if (!in_array($collection, $names, true)) {
        throw new UnexpectedValueException('The faction collection is unavailable.');
    }

    $records = $api->getRecords(
        service_id: $serviceId,
        namespace: $namespace,
        collection: $collection,
        filters: $filters,
        c_limit: 1,
        c_show: 'faction_id,name',
    );
    $rows = $records['faction_list'] ?? [];
    if (count($rows) !== 1 || ($rows[0]->faction_id ?? null) !== '1') {
        throw new UnexpectedValueException('Census did not return the requested faction.');
    }

    $count = $api->countRecords($serviceId, $namespace, $collection, $filters);
    if ($count->getCount() !== 1) {
        throw new UnexpectedValueException('Census did not return the expected count.');
    }

    echo json_encode($rows[0], JSON_PRETTY_PRINT | JSON_THROW_ON_ERROR), PHP_EOL;
} catch (Throwable $error) {
    fwrite(STDERR, 'Census example failed (' . get_class($error) . ').' . PHP_EOL);
    exit(1);
}
