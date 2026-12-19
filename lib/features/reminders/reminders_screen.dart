import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/cat_store.dart';
import '../../app/reminder_store.dart';
import '../../core/formatters.dart';
import '../../core/models/care_reminder.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/page_content.dart';
import '../../shared/widgets/record_tile.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({
    required this.catStore,
    required this.reminderStore,
    super.key,
  });

  final CatStore catStore;
  final ReminderStore reminderStore;

  Future<void> _toggleCompleted(
    BuildContext context,
    CareReminder reminder,
  ) async {
    try {
      final updated = await reminderStore.toggleCompleted(
        reminder,
        catName: catStore.profile?.name,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              updated.completed
                  ? 'Aviso marcado como completado.'
                  : 'Aviso reactivado en próximos.',
            ),
          ),
        );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('No pudimos actualizar el recordatorio.'),
          ),
        );
    }
  }

  Future<void> _sendTestNotification(BuildContext context) async {
    try {
      await reminderStore.sendTestNotification(catName: catStore.profile?.name);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Aviso de prueba enviado para dentro de 2 segundos.'),
          ),
        );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('No pudimos programar la notificación de prueba.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([catStore, reminderStore]),
    builder: (context, _) {
      final cat = catStore.profile;
      final upcoming = reminderStore.upcomingReminders;
      final completed = reminderStore.completedReminders;
      final permission = reminderStore.permissionStatus;

      return PageContent(
        title: 'Recordatorios',
        children: [
          if (cat == null) ...[
            const EmptyState(
              icon: CupertinoIcons.bell,
              title: 'Primero crea el perfil de tu gato',
              message: 'Los recordatorios se guardan junto al perfil local de tu gato.',
            ),
            FilledButton(
              key: const Key('reminders-create-profile'),
              onPressed: () => context.go('/home/profile/edit'),
              child: const Text('Crear perfil'),
            ),
          ] else ...[
            if (!permission.isGranted)
              _PermissionBanner(
                denied: permission.name == 'denied',
                onConfigure: () => context.go('/reminders/permission'),
              ),
            if (upcoming.isEmpty && completed.isEmpty)
              const EmptyState(
                icon: CupertinoIcons.bell,
                title: 'Sin avisos programados',
                message: 'Programa vacunas, medicamentos o controles de peso en este dispositivo.',
              )
            else ...[
              Semantics(
                header: true,
                child: Text(
                  'Próximos avisos',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 12),
              if (upcoming.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Text(
                    'No tienes avisos pendientes.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                )
              else
                for (final reminder in upcoming)
                  _ReminderTile(
                    key: Key('reminder-${reminder.id}'),
                    reminder: reminder,
                    onTap: () => context.go('/reminders/edit/${reminder.id}'),
                    onToggle: () => _toggleCompleted(context, reminder),
                  ),
              if (completed.isNotEmpty) ...[
                const SizedBox(height: 20),
                Semantics(
                  header: true,
                  child: Text(
                    'Completados',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 12),
                for (final reminder in completed)
                  _ReminderTile(
                    key: Key('reminder-${reminder.id}'),
                    reminder: reminder,
                    onTap: () => context.go('/reminders/edit/${reminder.id}'),
                    onToggle: () => _toggleCompleted(context, reminder),
                  ),
              ],
              const SizedBox(height: 8),
              Text(
                'Puedes editar o marcar una tarea.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('add-reminder'),
              onPressed: () => context.go('/reminders/new'),
              icon: const Icon(CupertinoIcons.add),
              label: const Text('Nuevo recordatorio'),
            ),
            if (permission.isGranted) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('reminder-test-notification'),
                onPressed: () => _sendTestNotification(context),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(44, 48),
                  side: const BorderSide(color: AppColors.purple),
                  foregroundColor: AppColors.purple,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(CupertinoIcons.bell_circle, size: 20),
                label: const Text('Probar aviso en este dispositivo'),
              ),
            ],
          ],
        ],
      );
    },
  );
}

class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner({required this.denied, required this.onConfigure});
  final bool denied;
  final VoidCallback onConfigure;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 20),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.selection,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const ExcludeSemantics(
              child: Icon(
                CupertinoIcons.bell,
                color: AppColors.purple,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                denied
                    ? 'Las notificaciones están desactivadas'
                    : 'Activa los avisos en este teléfono',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          denied
              ? 'Tus tareas siguen guardadas aquí, pero el sistema no mostrará alertas hasta habilitarlas.'
              : 'Necesarias para avisarte a la hora programada.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        TextButton(
          key: const Key('reminders-open-permission'),
          style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
          onPressed: onConfigure,
          child: const Text('Activar avisos'),
        ),
      ],
    ),
  );
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    required this.reminder,
    required this.onTap,
    required this.onToggle,
    super.key,
  });

  final CareReminder reminder;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final overdue = reminder.isOverdue(DateTime.now());
    final schedule = formatReminderSchedule(
      reminder.scheduledDate,
      reminder.scheduledHour,
      reminder.scheduledMinute,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            Semantics(
              button: true,
              toggled: reminder.completed,
              label: reminder.completed
                  ? 'Marcar ${reminder.title} como pendiente'
                  : 'Marcar ${reminder.title} como completado',
              child: InkWell(
                key: Key('reminder-toggle-${reminder.id}'),
                onTap: onToggle,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(16),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 52,
                    minHeight: 72,
                  ),
                  child: Center(
                    child: Icon(
                      reminder.completed
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.circle,
                      color: reminder.completed
                          ? AppColors.purple
                          : AppColors.border,
                      size: 26,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: InkWell(
                onTap: onTap,
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 14, 16, 14),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: reminder.completed
                                ? AppColors.background
                                : AppColors.selection,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            careIcon(reminder.kind),
                            color: reminder.completed
                                ? AppColors.secondary
                                : AppColors.purple,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reminder.title,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    decoration: reminder.completed
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: reminder.completed
                                        ? AppColors.secondary
                                        : AppColors.ink,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${reminder.kind.label} · $schedule',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: overdue
                                        ? AppColors.error
                                        : AppColors.secondary,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  reminder.notifyDevice
                                      ? CupertinoIcons.bell
                                      : CupertinoIcons.bell_slash,
                                  size: 14,
                                  color: AppColors.secondary,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    overdue
                                        ? 'Pendiente de revisar'
                                        : reminder.notifyDevice
                                        ? 'Con aviso en este dispositivo'
                                        : 'Solo en lista local',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        CupertinoIcons.chevron_right,
                        size: 18,
                        color: AppColors.secondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
