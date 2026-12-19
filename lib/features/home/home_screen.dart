import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/cat_store.dart';
import '../../app/reminder_store.dart';
import '../../core/formatters.dart';
import '../../core/models/care_reminder.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/cat_avatar.dart';
import '../../shared/widgets/page_content.dart';
import '../../shared/widgets/record_tile.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.store,
    required this.reminderStore,
    super.key,
  });

  final CatStore store;
  final ReminderStore reminderStore;

  Future<void> _completeNextReminder(
    BuildContext context,
    CareReminder reminder,
  ) async {
    try {
      await reminderStore.toggleCompleted(
        reminder,
        catName: store.profile?.name,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Próxima tarea marcada como completada.'),
          ),
        );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('No pudimos actualizar la tarea.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, reminderStore]),
    builder: (context, _) {
      final cat = store.profile;
      final nextReminder = reminderStore.nextReminder;
      return PageContent(
        title: 'Inicio',
        children: [
          Material(
            color: AppColors.selection,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: const Key('open-profile'),
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.go('/home/profile'),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CatAvatar(
                      photos: store.photos,
                      photoName: cat?.photoName,
                      size: 64,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cat?.name ?? 'Tu gato',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Ver perfil',
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(color: AppColors.purple),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      CupertinoIcons.chevron_right,
                      color: AppColors.purple,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          if (cat == null) ...[
            const EmptyState(
              icon: CupertinoIcons.paw,
              title: 'Todo empieza con su historia',
              message: 'Crea su perfil para empezar a organizar el cuidado de tu gato.',
            ),
            FilledButton(
              key: const Key('home-create-profile'),
              onPressed: () => context.go('/home/profile/edit'),
              child: const Text('Crear perfil'),
            ),
          ] else ...[
            Semantics(
              header: true,
              child: Text(
                'Próxima tarea',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 12),
            if (nextReminder == null)
              Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  key: const Key('home-no-reminder'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => context.go('/reminders/new'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        ExcludeSemantics(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.selection,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              CupertinoIcons.bell,
                              color: AppColors.purple,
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
                                'Sin avisos próximos',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Programa una vacuna, medicamento o control.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          CupertinoIcons.chevron_right,
                          size: 18,
                          color: AppColors.secondary,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              _NextReminderCard(
                reminder: nextReminder,
                onOpen: () => context.go('/reminders/edit/${nextReminder.id}'),
                onComplete: () => _completeNextReminder(context, nextReminder),
              ),
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text(
                'Acciones rápidas',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  key: const Key('home-add-record'),
                  onPressed: () => context.go('/history/new'),
                  icon: const Icon(CupertinoIcons.add),
                  label: const Text('Registro'),
                ),
                OutlinedButton.icon(
                  key: const Key('home-add-reminder'),
                  onPressed: () => context.go('/reminders/new'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 52),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    side: const BorderSide(color: AppColors.purple, width: 1.5),
                    foregroundColor: AppColors.purple,
                    backgroundColor: AppColors.surface,
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(CupertinoIcons.bell),
                  label: const Text('Aviso'),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Semantics(
              header: true,
              child: Text(
                'Actividad reciente',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 16),
            if (store.records.isEmpty)
              const EmptyState(
                icon: CupertinoIcons.list_bullet,
                title: 'Sin registros todavía',
                message: 'Agrega el primer peso, vacuna, medicamento o evento de tu gato.',
              )
            else
              for (final record in store.records.take(3))
                RecordTile(
                  record: record,
                  onTap: () => context.go('/history/record/${record.id}'),
                ),
            TextButton(
              onPressed: () => context.go('/history'),
              child: const Text('Ver historial completo'),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Su información permanece en este dispositivo.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      );
    },
  );
}

class _NextReminderCard extends StatelessWidget {
  const _NextReminderCard({
    required this.reminder,
    required this.onOpen,
    required this.onComplete,
  });

  final CareReminder reminder;
  final VoidCallback onOpen;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final overdue = reminder.isOverdue(DateTime.now());
    final schedule = formatReminderSchedule(
      reminder.scheduledDate,
      reminder.scheduledHour,
      reminder.scheduledMinute,
    );
    return Material(
      key: const Key('home-next-reminder'),
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Marcar ${reminder.title} como completado',
            child: InkWell(
              key: const Key('home-next-reminder-complete'),
              onTap: onComplete,
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(16),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 52, minHeight: 72),
                child: const Center(
                  child: Icon(
                    CupertinoIcons.circle,
                    color: AppColors.border,
                    size: 26,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: onOpen,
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
                          color: AppColors.selection,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          careIcon(reminder.kind),
                          color: AppColors.purple,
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
                            style: Theme.of(context).textTheme.titleMedium,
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
    );
  }
}
