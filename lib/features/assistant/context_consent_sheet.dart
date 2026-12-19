import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/cat_store.dart';
import '../../app/reminder_store.dart';
import '../../core/models/assistant_models.dart';
import '../../core/theme/app_theme.dart';

class ContextConsentSheet extends StatefulWidget {
  const ContextConsentSheet({
    required this.initialScope,
    required this.catStore,
    required this.reminderStore,
    super.key,
  });

  final SharedContextScope initialScope;
  final CatStore catStore;
  final ReminderStore reminderStore;

  @override
  State<ContextConsentSheet> createState() => _ContextConsentSheetState();
}

class _ContextConsentSheetState extends State<ContextConsentSheet> {
  late SharedContextScope _scope = widget.initialScope;

  @override
  Widget build(BuildContext context) {
    final preview = _scope.buildAuthorizedContext(
      profile: widget.catStore.profile,
      latestWeight: widget.catStore.latestWeight,
      records: widget.catStore.records,
      upcomingReminders: widget.reminderStore.upcomingReminders,
    );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  const ExcludeSemantics(
                    child: Icon(
                      CupertinoIcons.shield_lefthalf_fill,
                      color: AppColors.purple,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Datos autorizados para esta consulta',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: [
                  Text(
                    'Tú eliges exactamente qué datos locales puede ver el asistente al responder.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  _ScopeSwitch(
                    tileKey: const Key('consent-profile'),
                    title: 'Perfil del gato',
                    subtitle: 'Nombre, raza y nacimiento aproximado',
                    value: _scope.shareProfile,
                    onChanged: (v) => setState(
                      () => _scope = _scope.copyWith(shareProfile: v),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ScopeSwitch(
                    tileKey: const Key('consent-weight'),
                    title: 'Último peso',
                    subtitle: 'Peso más reciente en kg y su fecha',
                    value: _scope.shareWeight,
                    onChanged: (v) => setState(
                      () => _scope = _scope.copyWith(shareWeight: v),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ScopeSwitch(
                    tileKey: const Key('consent-history'),
                    title: 'Historial reciente',
                    subtitle: 'Hasta los últimos 5 cuidados registrados',
                    value: _scope.shareHistory,
                    onChanged: (v) => setState(
                      () => _scope = _scope.copyWith(shareHistory: v),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ScopeSwitch(
                    tileKey: const Key('consent-reminders'),
                    title: 'Próximos avisos',
                    subtitle: 'Hasta 3 recordatorios pendientes',
                    value: _scope.shareReminders,
                    onChanged: (v) => setState(
                      () => _scope = _scope.copyWith(shareReminders: v),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.selection),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Vista previa de lo que se compartirá',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          preview.isEmpty
                              ? 'No se enviará ningún dato del perfil ni del historial.'
                              : preview,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const Key('consent-apply'),
                    onPressed: () => Navigator.of(context).pop(_scope),
                    child: const Text('Aplicar permisos'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScopeSwitch extends StatelessWidget {
  const _ScopeSwitch({
    required this.tileKey,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final Key tileKey;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.border),
    ),
    child: SwitchListTile(
      key: tileKey,
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.purple,
      title: Text(title),
      subtitle: Text(subtitle),
    ),
  );
}
