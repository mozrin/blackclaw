import 'dart:convert';

import 'package:json_bigint/json_bigint.dart';

import 'census_client.dart';

/// Prepare a PlanetSide WebSocket subscription for the caller's transport.
class EventSubscription {
  EventSubscription({
    required String serviceId,
    String environment = 'ps2',
    List<String> characters = const [],
    List<String> worlds = const [],
    List<String> eventNames = const ['all'],
    bool matchBoth = false,
  }) {
    if (characters.isEmpty && worlds.isEmpty) {
      throw ArgumentError('Select a character or world for the Census subscription');
    }
    url = Uri.parse('@CENSUS_EVENT_ENDPOINT@').replace(queryParameters: {
      'environment': environment,
      'service-id': 's:$serviceId',
    });
    message = jsonEncode({
      'service': '@CENSUS_EVENT_SERVICE@',
      'action': '@CENSUS_EVENT_ACTION@',
      'characters': characters,
      'worlds': worlds,
      'eventNames': eventNames,
      'logicalAndCharactersWithWorlds': matchBoth,
    });
  }

  late final Uri url;
  late final String message;

  static CensusDocument decode(String frame) {
    final decoded = decodeJson(frame);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('A Census event frame must be a JSON object');
    }
    return decoded;
  }
}
