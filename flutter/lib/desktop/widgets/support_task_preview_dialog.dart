import 'package:flutter/material.dart';
import 'package:flutter_hbb/models/support_task_link.dart';

class SupportTaskPreviewDialog extends StatefulWidget {
  const SupportTaskPreviewDialog({
    super.key,
    required this.task,
    required this.loadPreview,
  });

  final SupportTaskLink task;
  final Future<SupportTaskPreview> Function() loadPreview;

  @override
  State<SupportTaskPreviewDialog> createState() =>
      _SupportTaskPreviewDialogState();
}

class _SupportTaskPreviewDialogState extends State<SupportTaskPreviewDialog> {
  bool _loading = false;
  SupportTaskPreview? _preview;
  String? _error;

  Future<void> _checkTask() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.loadPreview();
      if (mounted) setState(() => _preview = result);
    } on SupportTaskPreviewError catch (error) {
      if (mounted) {
        setState(
          () => _error = switch (error) {
            SupportTaskPreviewError.signInRequired =>
              'Войдите в SDOdesk через Битрикс24 и повторите.',
            SupportTaskPreviewError.apiNotConfigured =>
              'Укажите HTTPS API SDOdesk в настройках сети.',
            SupportTaskPreviewError.notAvailable =>
              'Заявка не найдена или недоступна вашему аккаунту.',
            SupportTaskPreviewError.unavailable =>
              'Не удалось получить заявку. Попробуйте позже.',
            SupportTaskPreviewError.invalidResponse =>
              'Сервер вернул неполные данные заявки.',
          },
        );
      }
    } catch (_) {
      if (mounted)
        setState(
          () => _error = 'Не удалось получить заявку. Попробуйте позже.',
        );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Заявка №' + widget.task.taskId),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Предпросмотр заявки. Удалённый сеанс не запускается.'),
        if (_preview != null) ...[
          const SizedBox(height: 12),
          Text('Компьютер: ' + _preview!.deviceName),
        ],
        if (_error != null) ...[const SizedBox(height: 12), Text(_error!)],
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Закрыть'),
      ),
      if (_preview == null)
        FilledButton(
          onPressed: _loading ? null : _checkTask,
          child: Text(_loading ? 'Проверяем…' : 'Проверить заявку'),
        ),
    ],
  );
}
