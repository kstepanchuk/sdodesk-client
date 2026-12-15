import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// A reference only. The link carries no server, device ID, or credentials.
class SupportTaskLink {
  const SupportTaskLink._(this.taskId);

  final String taskId;
  static final _format = RegExp(r'^sdodesk://support-task/([1-9][0-9]{0,9})$');

  static bool isCandidate(String url) {
    final uri = Uri.tryParse(url);
    return uri?.scheme == 'sdodesk' && uri?.host == 'support-task';
  }

  static SupportTaskLink? parse(String url) {
    final match = _format.firstMatch(url);
    if (match == null || match.end != url.length) return null;
    return SupportTaskLink._(match.group(1)!);
  }
}

enum SupportTaskPreviewError implements Exception {
  signInRequired,
  apiNotConfigured,
  notAvailable,
  unavailable,
  invalidResponse,
}

class SupportTaskPreview {
  const SupportTaskPreview._(this.deviceName);

  final String deviceName;
}

/// Fetch only after a local click. The API origin comes exclusively from the
/// client's explicit HTTPS configuration, never the incoming link.
Future<SupportTaskPreview> loadSupportTaskPreview({
  required http.Client client,
  required SupportTaskLink task,
  required String configuredApi,
  required String activeApi,
  required String sessionToken,
  Duration timeout = const Duration(seconds: 8),
}) async {
  if (sessionToken.trim().isEmpty) {
    throw SupportTaskPreviewError.signInRequired;
  }
  final configured = Uri.tryParse(configuredApi.trim());
  final active = Uri.tryParse(activeApi.trim());
  if (configured == null ||
      active == null ||
      !_isHttpsOrigin(configured) ||
      !_isHttpsOrigin(active) ||
      configured.origin != active.origin) {
    throw SupportTaskPreviewError.apiNotConfigured;
  }

  final target = configured.replace(
    path: '/api/sdo/support-tasks/' + task.taskId,
  );
  final request = http.Request('GET', target)
    ..followRedirects = false
    ..headers['Accept'] = 'application/json'
    ..headers['Authorization'] = 'Bearer $sessionToken';

  return _readPreview(client, request, task.taskId).timeout(timeout);
}

bool _isHttpsOrigin(Uri uri) =>
    uri.scheme == 'https' &&
    uri.hasAuthority &&
    uri.host.isNotEmpty &&
    uri.userInfo.isEmpty &&
    !uri.hasQuery &&
    !uri.hasFragment &&
    (uri.path.isEmpty || uri.path == '/');

Future<SupportTaskPreview> _readPreview(
  http.Client client,
  http.Request request,
  String taskId,
) async {
  final response = await client.send(request);
  switch (response.statusCode) {
    case 401:
      throw SupportTaskPreviewError.signInRequired;
    case 403:
    case 404:
      throw SupportTaskPreviewError.notAvailable;
    case 200:
      break;
    default:
      throw SupportTaskPreviewError.unavailable;
  }

  const maxBytes = 8192;
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in response.stream) {
    if (bytes.length + chunk.length > maxBytes) {
      throw SupportTaskPreviewError.invalidResponse;
    }
    bytes.add(chunk);
  }
  final Object? body;
  try {
    body = jsonDecode(utf8.decode(bytes.takeBytes()));
  } on FormatException {
    throw SupportTaskPreviewError.invalidResponse;
  }
  if (body is! Map<String, dynamic> || body['task_id']?.toString() != taskId) {
    throw SupportTaskPreviewError.invalidResponse;
  }
  final device = body['device_name'];
  if (device is! String ||
      device.trim().isEmpty ||
      device.length > 100 ||
      device.codeUnits.any((unit) => unit < 32 || unit == 127)) {
    throw SupportTaskPreviewError.invalidResponse;
  }
  return SupportTaskPreview._(device.trim());
}
