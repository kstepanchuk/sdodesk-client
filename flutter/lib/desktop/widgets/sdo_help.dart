import 'dart:convert';
import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:http/http.dart' as http;

WindowController? _panel;
bool _opening = false;

Future<void> showHelpPanel() async {
  if (_opening) return;
  _opening = true;
  try {
    final window = _panel ??= await DesktopMultiWindow.createWindow('{"sdoHelp":true}');
    await window.setTitle('SDOdesk • Помощь');
    await window.setFrame(const Rect.fromLTWH(60, 100, 320, 116));
    await window.show();
  } catch (_) {
    _panel = null;
    debugPrint('SDOdesk help window unavailable');
  } finally {
    _opening = false;
  }
}

Future<String> requestHelp(int sender) async {
  if (_panel?.windowId != sender) return 'Откройте виджет из SDOdesk';
  final token = bind.mainGetLocalOption(key: 'access_token');
  if (token.isEmpty) return 'Войдите в SDOdesk';
  final api = Uri.tryParse(await bind.mainGetApiServer());
  if (api == null || api.scheme != 'https' || api.host.isEmpty ||
      api.userInfo.isNotEmpty) return 'Настройте HTTPS API в SDOdesk';
  final id = (await bind.mainGetMyId()).trim();
  if (id.isEmpty) return 'Дождитесь ID компьютера';
  final client = http.Client();
  try {
    final req = http.Request('POST', api.resolve('/api/sdo/help'))
      ..followRedirects = false
      ..headers['Authorization'] = 'Bearer $token'
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({'id': id});
    final res = await client.send(req).then(http.Response.fromStream)
        .timeout(const Duration(seconds: 12));
    if (res.statusCode == 401) return 'Войдите в SDOdesk повторно';
    if (res.statusCode == 429) return 'Повторите через минуту';
    if (res.statusCode == 503 || res.statusCode == 404) return 'Сервис помощи не настроен';
    if (res.statusCode == 200 && jsonDecode(res.body)['sent'] == true) {
      return 'Заявка отправлена';
    }
    return 'Отправка не подтверждена';
  } finally {
    client.close();
  }
}

class HelpPanel extends StatefulWidget {
  final WindowController window;
  const HelpPanel(this.window, {super.key});
  @override
  State<HelpPanel> createState() => _HelpPanelState();
}

class _HelpPanelState extends State<HelpPanel> {
  bool confirm = false;
  bool busy = false;
  String status = 'Помощь с компьютером';

  Future<void> send() async {
    setState(() {
      confirm = false;
      busy = true;
      status = 'Отправляем…';
    });
    String result;
    try {
      result = await DesktopMultiWindow.invokeMethod(0, 'sdoHelpSend', null)
          .timeout(const Duration(seconds: 16)) as String;
    } catch (_) {
      result = 'Нет ответа от SDOdesk';
    }
    if (mounted) setState(() {
      busy = false;
      status = result;
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Material(
      color: const Color(0xff174738),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Row(children: [
          Expanded(child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (_) => widget.window.startDragging(),
            child: Row(children: [
              const Icon(Icons.drag_indicator, color: Colors.white70),
              Expanded(child: Text(confirm ? 'Передать имя и ID в Битрикс24?' : status,
                  style: const TextStyle(color: Colors.white, fontSize: 14))),
            ]),
          )),
          IconButton(tooltip: 'Свернуть', onPressed: () => widget.window.minimize(),
              icon: const Icon(Icons.remove, color: Colors.white)),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (confirm) TextButton(onPressed: () => setState(() => confirm = false),
              child: const Text('Отмена', style: TextStyle(color: Colors.white))),
          FilledButton.tonal(onPressed: busy ? null : confirm ? send :
              () => setState(() => confirm = true),
              child: Text(confirm ? 'Отправить' : 'Попросить помощи')),
        ]),
      ]),
    ),
  );
}
