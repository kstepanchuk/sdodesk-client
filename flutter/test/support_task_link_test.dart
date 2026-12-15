import 'package:flutter_hbb/models/support_task_link.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const valid = 'sdodesk://support-task/123';
  const api = 'https://support.example.com';
  final task = SupportTaskLink.parse(valid)!;

  Future<SupportTaskPreview> load(
    http.Client client, {
    String configuredApi = api,
    String activeApi = api,
    String token = 'fixture-token',
  }) => loadSupportTaskPreview(
    client: client,
    task: task,
    configuredApi: configuredApi,
    activeApi: activeApi,
    sessionToken: token,
  );

  test('only an ID is accepted in a support task link', () {
    expect(task.taskId, '123');
    expect(SupportTaskLink.isCandidate(valid), isTrue);
    for (final url in [
      'sdodesk://support-task',
      'sdodesk://support-task/0',
      'sdodesk://support-task/-1',
      'sdodesk://support-task/01',
      'sdodesk://support-task/123\n',
      'sdodesk://support-task/12345678901',
      'sdodesk://support-task/123/device',
      'sdodesk://support-task/123?address=example.com',
      'sdodesk://support-task/123?password=x',
      'sdodesk://support-task/123#x',
      'sdodesk://user@support-task/123',
      'sdodesk://support-task:443/123',
      'sdodesk://support-task/%31%32%33',
      'https://support-task/123',
    ]) {
      expect(SupportTaskLink.parse(url), isNull, reason: url);
    }
    expect(
      SupportTaskLink.isCandidate('sdodesk://support-task/123?x=1'),
      isTrue,
    );
  });

  test('the preview uses the configured HTTPS API and no redirects', () async {
    final client = MockClient((request) async {
      expect(request.url.toString(), api + '/api/sdo/support-tasks/123');
      expect(request.method, 'GET');
      expect(request.followRedirects, isFalse);
      expect(request.headers['Authorization'], 'Bearer fixture-token');
      return http.Response('{"task_id":123,"device_name":"Test PC"}', 200);
    });
    addTearDown(client.close);
    expect((await load(client)).deviceName, 'Test PC');
  });

  test('missing login or a different API origin makes no request', () async {
    final client = MockClient(
      (_) async => throw StateError('unexpected request'),
    );
    addTearDown(client.close);
    await expectLater(
      load(client, token: ''),
      throwsA(SupportTaskPreviewError.signInRequired),
    );
    await expectLater(
      load(client, activeApi: 'https://other.example.com'),
      throwsA(SupportTaskPreviewError.apiNotConfigured),
    );
    await expectLater(
      load(client, configuredApi: 'http://support.example.com'),
      throwsA(SupportTaskPreviewError.apiNotConfigured),
    );
    await expectLater(
      load(client, configuredApi: 'https://user@support.example.com'),
      throwsA(SupportTaskPreviewError.apiNotConfigured),
    );
  });

  test('missing or forbidden tasks do not return device information', () async {
    for (final status in [401, 403, 404, 302]) {
      final client = MockClient(
        (_) async => http.Response(
          '{"task_id":123,"device_name":"Must not be shown"}',
          status,
        ),
      );
      addTearDown(client.close);
      await expectLater(
        load(client),
        throwsA(switch (status) {
          401 => SupportTaskPreviewError.signInRequired,
          403 || 404 => SupportTaskPreviewError.notAvailable,
          _ => SupportTaskPreviewError.unavailable,
        }),
      );
    }
  });

  test('mismatched and oversized API responses fail closed', () async {
    for (final body in [
      '{"task_id":456,"device_name":"Wrong PC"}',
      '{"task_id":123,"device_name":""}',
      'not JSON',
      List.filled(9000, 'x').join(),
    ]) {
      final client = MockClient((_) async => http.Response(body, 200));
      addTearDown(client.close);
      await expectLater(
        load(client),
        throwsA(SupportTaskPreviewError.invalidResponse),
      );
    }
  });
}
