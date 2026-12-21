import 'dart:io';

import 'package:blackclaw_census/blackclaw_census.dart';

Future<void> main() async {
  final serviceId = Platform.environment['CENSUS_SERVICE_ID'] ?? 'example';
  final transport = BlackclawCensus(basePathOverride: Platform.environment['CENSUS_BASE_URL']);
  final census = CensusClient(serviceId: serviceId, transport: transport);
  const namespace = CensusNamespaces.ps2Pc;
  final inventory = await census.discover(namespace);
  final entries = (inventory['datatype_list'] as List).cast<CensusDocument>();
  final collection = entries.firstWhere((entry) => entry['name'] == 'faction')['name'] as String;
  final document = await census.query(namespace, collection, filters: {'faction_id': '1', 'c:limit': '1'});
  final rows = (document['${collection}_list'] as List).cast<CensusDocument>();
  stdout.writeln((rows.first['name'] as CensusDocument)['en']);

  final eq2 = Eq2Client(serviceId: serviceId, transport: transport);
  final character = await eq2.character(Platform.environment['CENSUS_CHARACTER_ID'] ?? '450971707027');
  if (character != null) {
    final location = character.raw['locationdata'] as CensusDocument?;
    stdout.writeln('${character.id} ${character.name} ${character.level} ${location?['world']}');
  }
  final frame = Platform.environment['CENSUS_EVENT_FIXTURE'];
  if (frame != null) {
    final tournament = await census.tournament('9007199254740993');
    stdout.writeln('Tournament: ${tournament?.description}');
    final subscription = EventSubscription(
      serviceId: serviceId,
      characters: ['9007199254740997'],
      eventNames: ['PlayerLogin'],
    );
    if (!subscription.message.contains('PlayerLogin')) {
      throw StateError('Census subscription did not include the requested event');
    }
    final payload = EventSubscription.decode(frame)['payload'] as CensusDocument;
    stdout.writeln('Event: ${payload['character_id']}');
  }
}
