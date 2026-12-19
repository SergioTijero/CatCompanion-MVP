import 'package:flutter/material.dart';

import '../core/storage/app_database.dart';
import '../core/storage/app_preferences.dart';
import '../core/storage/assistant_repository.dart';
import '../core/storage/cat_repository.dart';
import '../core/storage/reminder_repository.dart';
import '../core/theme/app_theme.dart';
import 'app.dart';
import 'assistant_store.dart';
import 'cat_store.dart';
import 'reminder_store.dart';

typedef _Startup = ({
  AppDatabase database,
  CatStore store,
  ReminderStore reminderStore,
  AssistantStore assistantStore,
  AppPreferences preferences,
  bool welcomeSeen,
});

class CatCompanionBootstrap extends StatefulWidget {
  const CatCompanionBootstrap({super.key});
  @override
  State<CatCompanionBootstrap> createState() => _CatCompanionBootstrapState();
}

class _CatCompanionBootstrapState extends State<CatCompanionBootstrap> {
  late Future<_Startup> _startup = _load();

  Future<_Startup> _load() async {
    final database = await AppDatabase.open();
    try {
      final preferences = AppPreferences(database);
      final store = CatStore(SqliteCatRepository(database));
      final reminderStore = ReminderStore(SqliteReminderRepository(database));
      final assistantStore = AssistantStore(
        SqliteAssistantRepository(database),
      );
      await store.load();
      await reminderStore.load();
      await assistantStore.load(catId: store.profile == null ? null : 1);
      return (
        database: database,
        store: store,
        reminderStore: reminderStore,
        assistantStore: assistantStore,
        preferences: preferences,
        welcomeSeen: await preferences.hasSeenWelcome(),
      );
    } catch (_) {
      await database.close();
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Startup>(
    future: _startup,
    builder: (context, snapshot) {
      final data = snapshot.data;
      if (data != null) {
        return CatCompanionApp(
          preferences: data.preferences,
          store: data.store,
          reminderStore: data.reminderStore,
          assistantStore: data.assistantStore,
          welcomeSeen: data.welcomeSeen,
        );
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: snapshot.hasError
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'No pudimos abrir tus datos locales.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: () => setState(() {
                              _startup = _load();
                            }),
                            child: const Text('Reintentar'),
                          ),
                        ],
                      )
                    : const CircularProgressIndicator(
                        semanticsLabel: 'Abriendo Cat Companion',
                      ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
