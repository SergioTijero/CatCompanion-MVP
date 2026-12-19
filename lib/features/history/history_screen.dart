import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/cat_store.dart';
import '../../core/models/care_record.dart';
import '../../shared/widgets/page_content.dart';
import '../../shared/widgets/record_tile.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({required this.store, super.key});
  final CatStore store;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  CareKind? _filter;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final records = widget.store.records
          .where((record) => _filter == null || record.kind == _filter)
          .toList();
      return PageContent(
        title: 'Historial',
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                key: const Key('filter-all'),
                label: const Text('Todos'),
                selected: _filter == null,
                onSelected: (_) => setState(() => _filter = null),
              ),
              for (final kind in CareKind.values)
                ChoiceChip(
                  key: Key('filter-${kind.value}'),
                  label: Text(switch (kind) {
                    CareKind.weight => 'Peso',
                    CareKind.vaccine => 'Vacunas',
                    CareKind.medication => 'Medicamentos',
                    CareKind.event => 'Eventos',
                  }),
                  selected: _filter == kind,
                  onSelected: (_) => setState(() => _filter = kind),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (records.isEmpty)
            EmptyState(
              icon: CupertinoIcons.doc_text,
              title: _filter == null
                  ? 'Sin registros todavía'
                  : 'Sin registros de ${_filter!.label.toLowerCase()}',
              message: _filter == null
                  ? 'Agrega el primer dato de tu gato para comenzar su historial.'
                  : 'Prueba con otro filtro o añade un nuevo cuidado.',
            )
          else ...[
            for (final record in records)
              RecordTile(
                key: Key('record-${record.id}'),
                record: record,
                onTap: () => context.go('/history/record/${record.id}'),
              ),
            Text(
              'Ordenado del más reciente.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
          ],
          FilledButton.icon(
            key: const Key('add-record'),
            onPressed: () => context.go(
              widget.store.profile == null
                  ? '/home/profile/edit'
                  : '/history/new',
            ),
            icon: const Icon(CupertinoIcons.add),
            label: Text(
              widget.store.profile == null ? 'Crear perfil' : 'Añadir registro',
            ),
          ),
        ],
      );
    },
  );
}
