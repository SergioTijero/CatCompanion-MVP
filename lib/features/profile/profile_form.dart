import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/cat_store.dart';
import '../../core/models/cat_profile.dart';
import '../../shared/widgets/cat_avatar.dart';
import '../../shared/widgets/form_components.dart';
import '../../shared/widgets/page_content.dart';

class ProfileForm extends StatefulWidget {
  const ProfileForm({required this.store, super.key});
  final CatStore store;
  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.store.profile?.name ?? '',
  );
  late final _breed = TextEditingController(
    text: widget.store.profile?.breed ?? '',
  );
  late DateTime? _birthDate = widget.store.profile?.birthDate;
  late String? _photo = widget.store.profile?.photoName;
  final _stagedPhotos = <String>{};
  bool _busy = false;
  String? _error;

  Future<void> _cleanup(String? name) async {
    try {
      await widget.store.photos.remove(name);
    } catch (_) {
      /* A cleanup failure must not undo a saved profile. */
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _breed.dispose();
    for (final name in _stagedPhotos.where(
      (name) => name != widget.store.profile?.photoName,
    )) {
      unawaited(_cleanup(name));
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (picked != null && mounted) {
        final name = await widget.store.photos.importPhoto(picked);
        if (!mounted) {
          await _cleanup(name);
          return;
        }
        _stagedPhotos.add(name);
        setState(() => _photo = name);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'No pudimos abrir esa foto. Prueba con otra imagen.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final existing = widget.store.profile;
    try {
      await widget.store.saveProfile(
        CatProfile(
          name: _name.text,
          birthDate: _birthDate,
          breed: _breed.text,
          photoName: _photo,
        ),
      );
      if (existing?.photoName != _photo) {
        unawaited(_cleanup(existing?.photoName));
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                existing == null
                    ? 'Perfil creado en este dispositivo.'
                    : 'Perfil actualizado.',
              ),
            ),
          );
        context.go(existing == null ? '/home' : '/home/profile');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'No pudimos guardar el perfil. Tus cambios siguen aquí para reintentar.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PageContent(
    title: widget.store.profile == null ? 'Crear perfil' : 'Editar perfil',
    children: [
      Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Datos básicos',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('profile-name'),
              controller: _name,
              enabled: !_busy,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                hintText: 'Ej. Napoleón',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Ingresa el nombre de tu gato'
                  : null,
            ),
            const SizedBox(height: 20),
            DateInput(
              key: const Key('profile-birth'),
              label: 'Nacimiento aproximado (opcional)',
              value: _birthDate,
              lastDate: DateTime.now(),
              canClear: true,
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _birthDate = value),
            ),
            const SizedBox(height: 24),
            TextFormField(
              key: const Key('profile-breed'),
              controller: _breed,
              enabled: !_busy,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Raza (opcional)',
                hintText: 'Ej. Mestizo',
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: CatAvatar(
                photos: widget.store.photos,
                photoName: _photo,
                size: 104,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('profile-photo'),
              onPressed: _busy ? null : _pickPhoto,
              icon: const Icon(CupertinoIcons.camera),
              label: Text(
                _photo == null ? 'Añadir foto (opcional)' : 'Cambiar foto',
              ),
            ),
            if (_photo != null)
              TextButton(
                onPressed: _busy ? null : () => setState(() => _photo = null),
                child: const Text('Quitar foto'),
              ),
            const SizedBox(height: 20),
            Text(
              'Puedes editar estos datos luego.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            FormError(_error),
            FilledButton(
              key: const Key('profile-save'),
              onPressed: _busy ? null : _save,
              child: Text(_busy ? 'Guardando…' : 'Guardar perfil'),
            ),
          ],
        ),
      ),
    ],
  );
}
