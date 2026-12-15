import 'dart:convert';

import 'package:flutter_hbb/models/server_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ticket path survives an export and clipboard import', () {
    final config = ServerConfig.fromOptions({
      'custom-rendezvous-server': 'id.example.com:21216',
      'relay-server': 'id.example.com:21217',
      'api-server': 'https://api.example.com',
      'key': 'public-key',
      'ticket-api-path': '/api/sdo/ticket',
    });
    final result = ServerConfig.decode(config.encode());
    expect(result.idServer, config.idServer);
    expect(result.relayServer, config.relayServer);
    expect(result.apiServer, config.apiServer);
    expect(result.key, config.key);
    expect(result.ticketApiPath, '/api/sdo/ticket');
  });

  test('legacy imports do not override the ticket path', () {
    const legacy = '{"host":"id.example.com","api":"https://api.example.com"}';
    expect(ServerConfig.decode(legacy).ticketApiPath, isNull);
    expect(
      ServerConfig.decode(ServerConfig(idServer: 'id.example.com').encode())
          .ticketApiPath,
      isNull,
    );
    expect(
      ServerConfig.decode('{"host":"id.example.com","ticket_api_path":""}')
          .ticketApiPath,
      isEmpty,
    );
  });

  test('rejects invalid ticket route shapes', () {
    for (final invalid in [
      '/api//ticket',
      '//other.example.com/ticket',
      'https://other.example.com/ticket',
      '/api/../ticket',
      '/api/%2e',
      '/api/ticket?value=1',
      '/api/ticket#part',
      '/api\\ticket',
      '/api/tic\nket',
      false,
      null,
    ]) {
      expect(
        () => ServerConfig.decode(
          jsonEncode({'host': 'id.example.com', 'ticket_api_path': invalid}),
        ),
        throwsFormatException,
        reason: '$invalid',
      );
    }
  });
}
