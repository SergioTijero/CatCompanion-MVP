import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/storage/app_preferences.dart';
import '../core/theme/app_theme.dart';
import 'assistant_store.dart';
import 'cat_store.dart';
import 'reminder_store.dart';
import 'router.dart';

class CatCompanionApp extends StatefulWidget {
  const CatCompanionApp({
    required this.preferences,
    required this.store,
    required this.reminderStore,
    required this.assistantStore,
    required this.welcomeSeen,
    super.key,
  });
  final AppPreferences preferences;
  final CatStore store;
  final ReminderStore reminderStore;
  final AssistantStore assistantStore;
  final bool welcomeSeen;
  @override
  State<CatCompanionApp> createState() => _CatCompanionAppState();
}

class _CatCompanionAppState extends State<CatCompanionApp> {
  late final GoRouter _router = createRouter(
    preferences: widget.preferences,
    store: widget.store,
    reminderStore: widget.reminderStore,
    assistantStore: widget.assistantStore,
    welcomeSeen: widget.welcomeSeen,
  );
  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Cat Companion',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    routerConfig: _router,
  );
}
