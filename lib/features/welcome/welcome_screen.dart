import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({required this.onContinue, super.key});
  final Future<void> Function() onContinue;
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _saving = false;
  String? _error;

  Future<void> _continue() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onContinue();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'No pudimos guardar tu preferencia. Inténtalo otra vez.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            children: [
              Text(
                'Cat Companion',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: AppColors.purple),
              ),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(
                  'Bienvenida',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 28),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(120),
                  child: Image.asset(
                    'assets/images/napoleon.jpeg',
                    width: 220,
                    height: 220,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -0.55),
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Todo sobre tu gato, en un solo lugar.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 16),
              Text(
                'Datos y recordatorios guardados en tu dispositivo.',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: AppColors.secondary),
              ),
              const SizedBox(height: 32),
              if (_error != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              FilledButton(
                key: const Key('welcome-continue'),
                onPressed: _saving ? null : _continue,
                child: Text(_saving ? 'Guardando…' : 'Crear perfil'),
              ),
              const SizedBox(height: 12),
              Text(
                'Sin cuenta. En este dispositivo.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
