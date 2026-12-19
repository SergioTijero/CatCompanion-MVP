import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/cat_store.dart';
import '../../app/reminder_store.dart';
import '../../core/models/care_record.dart';
import '../../core/models/care_reminder.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/form_components.dart';
import '../../shared/widgets/page_content.dart';
import '../../shared/widgets/record_tile.dart';

class ReminderForm extends StatefulWidget {
  const ReminderForm({
    required this.catStore,
    required this.reminderStore,
    this.reminder,
    super.key,
  });

  final CatStore catStore;
  final ReminderStore reminderStore;
  final CareReminder? reminder;

  @override
  State<ReminderForm> createState() => _ReminderFormState();
}

class _ReminderFormState extends State<ReminderForm> {
  final _form = GlobalKey<FormState>();
  late CareKind _kind = widget.reminder?.kind ?? CareKind.vaccine;
  late DateTime _date =
      widget.reminder?.scheduledDate ??
      DateTime.now().add(const Duration(days: 1));
  late int _hour = widget.reminder?.scheduledHour ?? 9;
  late int _minute = widget.reminder?.scheduledMinute ?? 0;
  late bool _notifyDevice = widget.reminder?.notifyDevice ?? true;
  late final _title = TextEditingController(text: widget.reminder?.title ?? '');
  late final _notes = TextEditingController(text: widget.reminder?.notes ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.reminderStore.saveReminder(
        CareReminder(
          id: widget.reminder?.id,
          title: _title.text,
          kind: _kind,
          scheduledDate: _date,
          scheduledHour: _hour,
          scheduledMinute: _minute,
          notifyDevice: _notifyDevice,
          completed: widget.reminder?.completed ?? false,
          completedAt: widget.reminder?.completedAt,
          notes: _notes.text,
          createdAt: widget.reminder?.createdAt ?? DateTime.now(),
        ),
        catName: widget.catStore.profile?.name,
      );
      if (!mounted) return;
      final needsPrompt =
          _notifyDevice &&
          widget.reminderStore.permissionStatus ==
              NotificationPermissionStatus.notDetermined;
      if (needsPrompt) {
        context.go('/reminders/permission');
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                widget.reminder == null
                    ? 'Recordatorio programado.'
                    : 'Recordatorio actualizado.',
              ),
            ),
          );
        context.go('/reminders');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'No pudimos guardar el recordatorio. Tus datos siguen aquí para reintentar.';
        });
      }
    }
  }

  Future<void> _delete() async {
    final existing = widget.reminder;
    if (existing?.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar aviso'),
        content: Text('¿Quieres eliminar "${existing!.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            key: const Key('reminder-delete-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.reminderStore.deleteReminder(existing!.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Recordatorio eliminado.')),
        );
      context.go('/reminders');
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'No pudimos eliminar este aviso. Inténtalo de nuevo.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.catStore.profile == null) {
      return PageContent(
        title: 'Nuevo aviso',
        children: [
          const Text('Primero crea el perfil de tu gato.'),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => context.go('/home/profile/edit'),
            child: const Text('Crear perfil'),
          ),
        ],
      );
    }

    return PageContent(
      title: widget.reminder == null ? 'Nuevo aviso' : 'Editar aviso',
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('reminder-title'),
                controller: _title,
                enabled: !_busy,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: '¿Qué necesitas recordar?',
                  hintText: 'Ej. Vacuna anual o desparasitación',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Escribe el título del recordatorio'
                    : null,
              ),
              const SizedBox(height: 24),
              Text('Tipo', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final kind in const [
                    CareKind.vaccine,
                    CareKind.medication,
                    CareKind.weight,
                    CareKind.event,
                  ])
                    ChoiceChip(
                      key: Key('reminder-kind-${kind.value}'),
                      avatar: Icon(careIcon(kind), size: 20),
                      label: Text(kind.label),
                      selected: _kind == kind,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _kind = kind),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              DateInput(
                key: const Key('reminder-date'),
                label: 'Fecha',
                value: _date,
                onChanged: _busy
                    ? null
                    : (value) {
                        if (value != null) setState(() => _date = value);
                      },
              ),
              const SizedBox(height: 24),
              TimeInput(
                key: const Key('reminder-time'),
                label: 'Hora',
                hour: _hour,
                minute: _minute,
                onChanged: _busy
                    ? null
                    : (value) => setState(() {
                        _hour = value.hour;
                        _minute = value.minute;
                      }),
              ),
              const SizedBox(height: 24),
              TextFormField(
                key: const Key('reminder-notes'),
                controller: _notes,
                enabled: !_busy,
                minLines: 2,
                maxLines: 4,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notas (opcional)',
                  hintText: 'Clínica, pauta o detalle útil',
                ),
              ),
              const SizedBox(height: 16),
              Material(
                color: AppColors.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: SwitchListTile(
                  key: const Key('reminder-notify'),
                  value: _notifyDevice,
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _notifyDevice = value),
                  activeThumbColor: AppColors.purple,
                  title: const Text('Avisarme en este dispositivo'),
                  subtitle: Text(
                    _notifyDevice
                        ? 'Activado · enviará una alerta local en la fecha elegida.'
                        : 'Desactivado · se mostrará solo en tu lista.',
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FormError(_error),
              FilledButton(
                key: const Key('reminder-save'),
                onPressed: _busy ? null : _save,
                child: Text(
                  _busy
                      ? 'Guardando…'
                      : widget.reminder == null
                      ? 'Programar aviso'
                      : 'Guardar cambios',
                ),
              ),
              if (widget.reminder != null) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  key: const Key('reminder-delete'),
                  onPressed: _busy ? null : _delete,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                    minimumSize: const Size(44, 48),
                  ),
                  icon: const Icon(CupertinoIcons.trash, size: 18),
                  label: const Text('Eliminar aviso'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
