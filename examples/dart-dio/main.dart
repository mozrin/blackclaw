import 'dart:convert';
import 'dart:io';

import 'package:blackclaw_census/blackclaw_census.dart';

Future<void> main() async {
  final serviceId = Platform.environment['CENSUS_SERVICE_ID'] ?? 'example';
  final client = BlackclawCensus();
  client.dio.options.connectTimeout = const Duration(seconds: 10);
  client.dio.options.receiveTimeout = const Duration(seconds: 10);

  try {
    final response = await client.getCensusApi().getRecords(
      serviceId: serviceId,
      namespace: 'ps2:v2',
      collection: 'faction',
      filters: {'faction_id': '1'},
      cColonLimit: 1,
      cColonShow: 'faction_id,name',
    );
    final rows = response.data?['faction_list'];

    if (rows is! List ||
        rows.length != 1 ||
        rows.single is! Map ||
        (rows.single as Map)['faction_id'].toString() != '1') {
      stderr.writeln('Census did not return the requested faction.');
      exitCode = 1;
      return;
    }
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(rows.single));
  } catch (error) {
    stderr.writeln('Census request failed (${error.runtimeType}).');
    exitCode = 1;
  } finally {
    client.dio.close();
  }
}
