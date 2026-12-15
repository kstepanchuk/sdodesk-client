import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/desktop/widgets/support_task_preview_dialog.dart';
import 'package:flutter_hbb/models/support_task_link.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('opening a task never contacts the API before a local click', (
    tester,
  ) async {
    var requests = 0;
    final result = Completer<SupportTaskPreview>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupportTaskPreviewDialog(
            task: SupportTaskLink.parse('sdodesk://support-task/123')!,
            loadPreview: () {
              requests++;
              return result.future;
            },
          ),
        ),
      ),
    );
    expect(find.text('Заявка №123'), findsOneWidget);
    expect(find.text('Подключиться'), findsNothing);
    expect(requests, 0);
    await tester.tap(find.text('Проверить заявку'));
    await tester.pump();
    expect(requests, 1);
    expect(find.text('Проверяем…'), findsOneWidget);
    result.completeError(SupportTaskPreviewError.signInRequired);
    await tester.pumpAndSettle();
    expect(
      find.text('Войдите в SDOdesk через Битрикс24 и повторите.'),
      findsOneWidget,
    );
    expect(requests, 1);
  });
  testWidgets('a successful lookup shows a workstation, not a session', (
    tester,
  ) async {
    final task = SupportTaskLink.parse('sdodesk://support-task/123')!;
    const api = 'https://support.example.com';
    final client = MockClient(
      (_) async =>
          http.Response('{"task_id":123,"device_name":"Test PC"}', 200),
    );
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupportTaskPreviewDialog(
            task: task,
            loadPreview: () => loadSupportTaskPreview(
              client: client,
              task: task,
              configuredApi: api,
              activeApi: api,
              sessionToken: 'fixture-token',
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Проверить заявку'));
    await tester.pumpAndSettle();
    expect(find.text('Компьютер: Test PC'), findsOneWidget);
    expect(find.text('Подключиться'), findsNothing);
  });
}
