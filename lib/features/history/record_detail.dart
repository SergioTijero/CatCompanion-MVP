import '../../core/formatters.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/cat_store.dart';
import '../../shared/widgets/page_content.dart';
import '../../shared/widgets/record_tile.dart';

class RecordDetail extends StatelessWidget {
  const RecordDetail({required this.store, required this.id, super.key});
  final CatStore store;
  final int? id;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final record = store.records.where((r) => r.id == id).firstOrNull;
      if (record == null) {
        return const PageContent(
          title: 'Registro no disponible',
          children: [Text('Este registro no se encuentra en el historial.')],
        );
      }
      return PageContent(
        title: 'Detalle del registro',
        children: [
          Text(
            recordTitle(record),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            '${record.kind.label} · ${formatDate(record.date)}',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 28),
          Text('Notas', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            record.notes.isEmpty ? 'Sin notas adicionales.' : record.notes,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 32),
          FilledButton(
            key: const Key('edit-record'),
            onPressed: () => context.go('/history/record/$id/edit'),
            child: const Text('Editar registro'),
          ),
        ],
      );
    },
  );
}
