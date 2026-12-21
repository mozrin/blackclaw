<?php

declare(strict_types=1);

use Blackclaw\Census\Configuration;
use Blackclaw\Census\Read\CensusClient\CensusClient;
use Blackclaw\Census\Read\Eq2Client\Eq2Client;

require dirname(__DIR__, 2) . '/packages/php/vendor/autoload.php';

$serviceId = getenv('CENSUS_SERVICE_ID') ?: 'example';
$config = new Configuration();
if ($baseUrl = getenv('CENSUS_BASE_URL')) {
    $config->setHost($baseUrl);
}

$census = new CensusClient(serviceId: $serviceId, configuration: $config);
$namespace = 'ps2:v2';
$inventory = $census->discover($namespace);
$collections = array_column(array_map(static fn($item) => $item->jsonSerialize(), $inventory->datatype_list), 'name');
$index = array_search('faction', $collections, true);
if ($index === false) {
    throw new UnexpectedValueException('Census did not advertise the faction collection.');
}
$collection = $collections[$index];
$faction = $census->query($namespace, $collection, ['faction_id' => '1', 'c:limit' => '1']);
echo $faction->get($collection . '_list')[0]->name->en, PHP_EOL;

$eq2 = new Eq2Client(serviceId: $serviceId, configuration: $config);
$character = $eq2->character(getenv('CENSUS_CHARACTER_ID') ?: '450971707027');
if ($character !== null) {
    echo $character->id, ' ', $character->name, ' ', $character->level, ' ', $character->raw->locationdata?->world, PHP_EOL;
}
