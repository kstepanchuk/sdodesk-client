import 'dart:convert';
import 'dart:typed_data';

/// Allow only an origin-relative API path, or an empty value to clear it.
bool isValidTicketApiPath(String path) {
  if (path.isEmpty) return true;
  final match = RegExp(r'^/[a-zA-Z0-9._~/-]+$').firstMatch(path);
  if (match?.end != path.length) return false;
  return path
      .substring(1)
      .split('/')
      .every(
        (segment) => segment.isNotEmpty && segment != '.' && segment != '..',
      );
}

class ServerConfig {
  late String idServer;
  late String relayServer;
  late String apiServer;
  late String key;
  String? ticketApiPath;

  ServerConfig({
    String? idServer,
    String? relayServer,
    String? apiServer,
    String? key,
    this.ticketApiPath,
  }) {
    this.idServer = idServer?.trim() ?? '';
    this.relayServer = relayServer?.trim() ?? '';
    this.apiServer = apiServer?.trim() ?? '';
    this.key = key?.trim() ?? '';
    ticketApiPath = ticketApiPath?.trim();
  }

  /// decode from shared string (from user shared or rustdesk-server generated)
  /// also see [encode]
  /// throw when decoding failure
  ServerConfig.decode(String msg) {
    var json = {};
    try {
      // back compatible
      json = jsonDecode(msg);
    } catch (err) {
      final input = msg.split('').reversed.join('');
      final bytes = base64Decode(base64.normalize(input));
      json = jsonDecode(utf8.decode(bytes, allowMalformed: true));
    }
    idServer = json['host'] ?? '';
    relayServer = json['relay'] ?? '';
    apiServer = json['api'] ?? '';
    key = json['key'] ?? '';
    final route = json['ticket_api_path'];
    if (json.containsKey('ticket_api_path') &&
        (route is! String || !isValidTicketApiPath(route.trim()))) {
      throw const FormatException('Invalid connection-ticket API path');
    }
    ticketApiPath = (route as String?)?.trim();
  }

  /// encode to shared string
  /// also see [ServerConfig.decode]
  String encode() {
    Map<String, String> config = {};
    config['host'] = idServer.trim();
    config['relay'] = relayServer.trim();
    config['api'] = apiServer.trim();
    config['key'] = key.trim();
    final route = ticketApiPath;
    if (route != null) {
      config['ticket_api_path'] = route.trim();
    }
    return base64UrlEncode(Uint8List.fromList(jsonEncode(config).codeUnits))
        .split('')
        .reversed
        .join();
  }

  /// from local options
  ServerConfig.fromOptions(Map<String, dynamic> options)
    : idServer = options['custom-rendezvous-server'] ?? "",
      relayServer = options['relay-server'] ?? "",
      apiServer = options['api-server'] ?? "",
      key = options['key'] ?? "",
      ticketApiPath = options['ticket-api-path'] as String?;
}
