import '../../core/formatters.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/cat_store.dart';
import '../../shared/widgets/cat_avatar.dart';
import '../../shared/widgets/page_content.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.store, super.key});
  final CatStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final cat = store.profile;
      final weight = store.latestWeight;
      return PageContent(
        title: 'Perfil del gato',
        children: cat == null
            ? [
                const EmptyState(
                  icon: CupertinoIcons.paw,
                  title: 'Aún no hay un perfil',
                  message:
                      'Agrega los datos de tu gato para organizar su cuidado.',
                ),
                FilledButton(
                  key: const Key('profile-create'),
                  onPressed: () => context.go('/home/profile/edit'),
                  child: const Text('Crear perfil'),
                ),
              ]
            : [
                Center(
                  child: CatAvatar(
                    photos: store.photos,
                    photoName: cat.photoName,
                    size: 128,
                    label: 'Foto de ${cat.name}',
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  cat.name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 28),
                _DataRow(
                  'Nacimiento aproximado',
                  cat.birthDate == null
                      ? 'Sin registrar'
                      : formatDate(cat.birthDate!),
                ),
                _DataRow(
                  'Raza',
                  cat.breed.isEmpty ? 'Sin registrar' : cat.breed,
                ),
                _DataRow(
                  'Último peso',
                  weight == null
                      ? 'Sin registrar'
                      : '${NumberFormat.decimalPattern('es').format(weight.weightKg)} kg · ${formatDate(weight.date)}',
                ),
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('profile-edit'),
                  onPressed: () => context.go('/home/profile/edit'),
                  child: const Text('Editar perfil'),
                ),
              ],
      );
    },
  );
}

class _DataRow extends StatelessWidget {
  const _DataRow(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}
