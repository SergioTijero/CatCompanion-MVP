import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/cat_store.dart';
import '../../core/models/care_record.dart';
import '../../shared/widgets/form_components.dart';
import '../../shared/widgets/page_content.dart';
import '../../shared/widgets/record_tile.dart';

class RecordForm extends StatefulWidget {
  const RecordForm({required this.store, this.record, super.key});
  final CatStore store;
  final CareRecord? record;
  @override
  State<RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends State<RecordForm> {
  final _form = GlobalKey<FormState>();
  late CareKind _kind = widget.record?.kind ?? CareKind.weight;
  late DateTime _date = widget.record?.date ?? DateTime.now();
  late final _title = TextEditingController(
    text: widget.record?.kind == CareKind.weight
        ? ''
        : widget.record?.title ?? '',
  );
  late final _weight = TextEditingController(
    text: widget.record?.weightKg?.toString().replaceAll('.', ',') ?? '',
  );
  late final _notes = TextEditingController(text: widget.record?.notes ?? '');
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _title.dispose();
    _weight.dispose();
    _notes.dispose();
    super.dispose();
  }

  double? _parseWeight() =>
      double.tryParse(_weight.text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.store.saveRecord(
        CareRecord(
          id: widget.record?.id,
          kind: _kind,
          title: _kind == CareKind.weight ? 'Peso registrado' : _title.text,
          date: _date,
          weightKg: _kind == CareKind.weight ? _parseWeight() : null,
          notes: _notes.text,
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                widget.record == null
                    ? 'Registro guardado en el historial.'
                    : 'Registro actualizado.',
              ),
            ),
          );
        context.go(
          widget.record == null
              ? '/history'
              : '/history/record/${widget.record!.id}',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'No pudimos guardar el registro. Tus cambios siguen aquí para reintentar.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.store.profile == null) {
      return PageContent(
        title: 'Nuevo registro',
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
      title: widget.record == null ? 'Nuevo registro' : 'Editar registro',
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tipo de registro',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final kind in CareKind.values)
                    ChoiceChip(
                      key: Key('kind-${kind.value}'),
                      avatar: Icon(careIcon(kind), size: 20),
                      label: Text(kind.label),
                      selected: _kind == kind,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _kind = kind),
                    ),
                ],
              ),
              const SizedBox(height: 28),
              if (_kind == CareKind.weight)
                TextFormField(
                  key: const Key('record-weight'),
                  controller: _weight,
                  enabled: !_busy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Peso (kg)',
                    hintText: 'Ej. 4,2',
                  ),
                  validator: (_) {
                    final value = _parseWeight();
                    return value == null || !value.isFinite || value <= 0
                        ? 'Ingresa un peso mayor que cero'
                        : null;
                  },
                )
              else
                TextFormField(
                  key: const Key('record-title'),
                  controller: _title,
                  enabled: !_busy,
                  maxLength: 120,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre o descripción',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Ingresa el nombre o la descripción'
                      : null,
                ),
              const SizedBox(height: 28),
              DateInput(
                key: const Key('record-date'),
                label: 'Fecha',
                value: _date,
                onChanged: _busy
                    ? null
                    : (value) {
                        if (value != null) setState(() => _date = value);
                      },
              ),
              const SizedBox(height: 28),
              TextFormField(
                key: const Key('record-notes'),
                controller: _notes,
                enabled: !_busy,
                minLines: 2,
                maxLines: 5,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notas (opcional)',
                  hintText: 'Detalles para el historial',
                ),
              ),
              const SizedBox(height: 20),
              FormError(_error),
              FilledButton(
                key: const Key('record-save'),
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Guardando…' : 'Guardar registro'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
