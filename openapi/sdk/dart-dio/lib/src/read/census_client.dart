import 'package:blackclaw_census/src/api.dart';
import 'package:blackclaw_census/src/api/public_census_api.dart';

typedef CensusDocument = Map<String, Object?>;

class CensusError implements Exception {
  CensusError(this.document);

  final CensusDocument document;

  @override
  String toString() => '${document['errorMessage'] ?? document['error'] ?? 'Census reported an error'}';
}

class CensusCharacter {
  CensusCharacter(this.id, this.name, this.level, this.raw);

  final String id;
  final String? name;
  final int? level;
  final CensusDocument raw;
}

class CensusClient {
  CensusClient({required this.serviceId, BlackclawCensus? transport})
      : _api = (transport ?? BlackclawCensus()).getPublicCensusApi();

  final String serviceId;
  final PublicCensusApi _api;

  Future<CensusDocument> discover(String namespace) async => _document(
        (await _api.discoverCollections(serviceId: serviceId, namespace: namespace)).data,
      );

  Future<CensusDocument> query(
    String namespace,
    String collection, {
    Map<String, Object?>? filters,
  }) async =>
      _document((await _api.queryCollection(
        serviceId: serviceId,
        namespace: namespace,
        collection: collection,
        query: filters,
      )).data);

  Future<CensusDocument> lookup(
    String namespace,
    String collection,
    String identifier, {
    Map<String, Object?>? filters,
  }) async =>
      _document((await _api.lookupRecord(
        serviceId: serviceId,
        namespace: namespace,
        collection: collection,
        identifier: identifier,
        query: filters,
      )).data);

  Future<int?> count(String namespace, String collection, {Map<String, Object?>? filters}) async {
    final reply = await _api.countCollection(
      serviceId: serviceId,
      namespace: namespace,
      collection: collection,
      query: filters,
    );
    final total = int.tryParse('${_document(reply.data)['count']}');
    if (total == null) {
      throw const FormatException('Census returned an invalid count');
    }
    return total < 0 ? null : total;
  }

  Future<CensusCharacter?> character(String namespace, String id) async {
    final eq2 = namespace == 'eq2';
    final reply = eq2
        ? await lookup(namespace, 'character', id)
        : await query(namespace, 'character', filters: {'character_id': id, 'c:limit': '1'});
    final record = _first(reply, 'character_list');
    if (record == null) {
      return null;
    }
    final name = record['name'];
    final planetSide = ['ps2', 'ps2ps4us', 'ps2ps4eu'].contains(namespace.split(':')[0]);
    final level = eq2
        ? _child(record['type'], 'level')
        : planetSide
            ? _child(record['battle_rank'], 'value')
            : record['level'];
    final firstName = name is String ? name : _child(name, 'first');
    return CensusCharacter(
      (record[eq2 ? 'id' : 'character_id'] ?? id).toString(),
      firstName is String ? firstName : null,
      int.tryParse('$level'),
      record,
    );
  }

  Future<CensusDocument?> tournament(String id) async => _first(
        await query('mtgo:v1', 'tournament_calendar', filters: {'tournamentid': id, 'c:limit': '1'}),
        'tournament_calendar_list',
      );
}

class Eq2Client {
  Eq2Client({required String serviceId, BlackclawCensus? transport})
      : _census = CensusClient(serviceId: serviceId, transport: transport);

  final CensusClient _census;

  Future<CensusCharacter?> character(String id) => _census.character('eq2', id);
}

CensusDocument _document(CensusDocument? value) {
  if (value == null) {
    throw const FormatException('Census returned an empty response');
  }
  final doc = _freeze(value) as CensusDocument;
  if (['error', 'errorCode', 'errorMessage'].any((key) => doc[key] != null)) {
    throw CensusError(doc);
  }
  return doc;
}

Object? _freeze(Object? value) {
  if (value is Map<String, Object?>) {
    return Map<String, Object?>.unmodifiable(value.map((key, child) => MapEntry(key, _freeze(child))));
  }
  if (value is List<Object?>) {
    return List<Object?>.unmodifiable(value.map(_freeze));
  }
  return value;
}

Object? _child(Object? value, String key) => value is CensusDocument ? value[key] : null;

CensusDocument? _first(CensusDocument reply, String key) {
  final rows = reply[key];
  if (rows is List<Object?>) {
    if (rows.isEmpty) {
      return null;
    }
    final first = rows.first;
    if (first is CensusDocument) {
      return first;
    }
  }
  throw FormatException('Census returned an invalid $key');
}
