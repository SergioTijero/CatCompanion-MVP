import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/reminder_store.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/page_content.dart';

class NotificationPermissionScreen extends StatefulWidget {
  const NotificationPermissionScreen({required this.reminderStore, super.key});

  final ReminderStore reminderStore;

  @override
  State<NotificationPermissionScreen> createState() =>
      _NotificationPermissionScreenState();
}

class _NotificationPermissionScreenState
    extends State<NotificationPermissionScreen> {
  bool _busy = false;
  bool _requested = false;

  Future<void> _activate() async {
    setState(() => _busy = true);
    try {
      final status = await widget.reminderStore.requestPermission();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _requested = true;
      });
      if (status.isGranted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Avisos activados en este dispositivo.'),
            ),
          );
        context.go('/reminders');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _requested = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.reminderStore,
    builder: (context, _) {
      final status = widget.reminderStore.permissionStatus;
      final isDenied = status == NotificationPermissionStatus.denied;
      final isGranted = status.isGranted;

      return PageContent(
        title: 'Avisos en este teléfono',
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.selection,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Icon(
                        isGranted
                            ? CupertinoIcons.bell_fill
                            : CupertinoIcons.bell,
                        size: 54,
                        color: AppColors.purple,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  isGranted
                      ? 'Notificaciones activadas'
                      : 'Permitir notificaciones',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  isDenied
                      ? 'El permiso está desactivado en iOS. Ábrelo en Ajustes para recibir avisos en este dispositivo.'
                      : 'Necesarias para avisarte sobre tareas programadas.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 28),
                if (isDenied)
                  FilledButton(
                    key: const Key('permission-settings'),
                    onPressed: _busy
                        ? null
                        : () => widget.reminderStore.openNotificationSettings(),
                    child: const Text('Abrir ajustes'),
                  )
                else if (isGranted)
                  FilledButton(
                    key: const Key('permission-done'),
                    onPressed: () => context.go('/reminders'),
                    child: const Text('Volver a recordatorios'),
                  )
                else
                  FilledButton(
                    key: const Key('permission-enable'),
                    onPressed: _busy ? null : _activate,
                    child: Text(_busy ? 'Solicitando…' : 'Activar avisos'),
                  ),
                const SizedBox(height: 16),
                Text(
                  _requested && isDenied
                      ? 'Tus recordatorios siguen guardados localmente.'
                      : 'Podrás cambiarlo en ajustes.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (!isGranted) ...[
                  const SizedBox(height: 12),
                  TextButton(
                    key: const Key('permission-skip'),
                    onPressed: _busy ? null : () => context.go('/reminders'),
                    child: const Text('Ahora no'),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    },
  );
}
