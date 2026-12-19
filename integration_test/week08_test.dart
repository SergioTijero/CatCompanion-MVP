import 'dart:io';

import 'package:cat_companion/app/app.dart';
import 'package:cat_companion/app/assistant_store.dart';
import 'package:cat_companion/app/cat_store.dart';
import 'package:cat_companion/app/reminder_store.dart';
import 'package:cat_companion/core/models/cat_profile.dart';
import 'package:cat_companion/core/storage/app_database.dart';
import 'package:cat_companion/core/storage/app_preferences.dart';
import 'package:cat_companion/core/storage/assistant_repository.dart';
import 'package:cat_companion/core/storage/cat_repository.dart';
import 'package:cat_companion/core/storage/profile_photos.dart';
import 'package:cat_companion/core/storage/reminder_repository.dart';
import 'package:cat_companion/features/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  Future<void> tapKey(WidgetTester tester, String key) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    for (var i = 0; i < 30 && tester.view.viewInsets.bottom > 0; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 100 && find.byKey(Key(key)).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.scrollUntilVisible(
      find.byKey(Key(key)),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    for (
      var i = 0;
      i < 100 && find.text('Guardando…').evaluate().isNotEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  testWidgets(
    'weeks07-08: profile, all care kinds, filters and native persistence',
    (tester) async {
      final location = path.join(
        await getDatabasesPath(),
        'week08_integration.db',
      );
      await deleteDatabase(location);
      var database = await AppDatabase.open(databasePath: location);
      var store = CatStore(SqliteCatRepository(database));
      var reminderStore = ReminderStore(SqliteReminderRepository(database));
      var assistantStore = AssistantStore(SqliteAssistantRepository(database));
      String? photoName;
      final photos = ProfilePhotos();
      try {
        await store.load();
        await reminderStore.load();
        await assistantStore.load();
        var preferences = AppPreferences(database);
        await tester.pumpWidget(
          CatCompanionApp(
            preferences: preferences,
            store: store,
            reminderStore: reminderStore,
            assistantStore: assistantStore,
            welcomeSeen: false,
          ),
        );
        await tester.pumpAndSettle();
        await tapKey(tester, 'welcome-continue');
        await tester.enterText(
          find.byKey(const Key('profile-name')),
          'Napoleón',
        );
        await tester.enterText(
          find.byKey(const Key('profile-breed')),
          'Mestizo',
        );
        await tapKey(tester, 'profile-save');
        expect(find.byType(HomeScreen), findsOneWidget);

        // Import a provided JPEG into the real iOS documents directory.
        final photoData = await rootBundle.load('assets/images/napoleon.jpeg');
        final source = File(
          path.join(
            (await getTemporaryDirectory()).path,
            'week08_selected.jpg',
          ),
        );
        await source.writeAsBytes(photoData.buffer.asUint8List());
        photoName = await photos.importPhoto(XFile(source.path));
        await source.delete();
        await store.saveProfile(
          CatProfile(
            name: 'Napoleón',
            birthDate: DateTime(2022, 4, 15),
            breed: 'Mestizo',
            photoName: photoName,
          ),
        );
        await tester.pumpAndSettle();
        await tapKey(tester, 'home-add-record');
        await tester.enterText(find.byKey(const Key('record-weight')), '4,2');
        await tapKey(tester, 'record-save');
        for (final item in [
          ('vaccine', 'Vacuna triple felina'),
          ('medication', 'Cuidado indicado'),
          ('event', 'Visita de control'),
        ]) {
          await tapKey(tester, 'add-record');
          await tester.tap(find.byKey(Key('kind-${item.$1}')));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const Key('record-title')),
            item.$2,
          );
          await tester.enterText(
            find.byKey(const Key('record-notes')),
            'Registro de prueba de ${item.$1}',
          );
          await tapKey(tester, 'record-save');
        }
        expect(store.records, hasLength(4));
        for (final kind in ['weight', 'vaccine', 'medication', 'event']) {
          await tester.tap(find.byKey(Key('filter-$kind')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              Key(
                'record-${['weight', 'vaccine', 'medication', 'event'].indexOf(kind) + 1}',
              ),
            ),
            findsOneWidget,
          );
        }
        await tester.tap(find.byKey(const Key('filter-weight')));
        await tester.pumpAndSettle();
        await tapKey(tester, 'record-1');
        await tapKey(tester, 'edit-record');
        await tester.enterText(find.byKey(const Key('record-weight')), '4,4');
        await tapKey(tester, 'record-save');

        await tester.tap(find.byKey(const Key('tab-0')));
        await tester.pumpAndSettle();
        await tapKey(tester, 'open-profile');
        await tapKey(tester, 'profile-edit');
        await tester.enterText(
          find.byKey(const Key('profile-breed')),
          'Atigrado naranja',
        );
        await tapKey(tester, 'profile-save');
        expect(store.records, hasLength(4));

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        store.dispose();
        reminderStore.dispose();
        assistantStore.dispose();
        await database.close();
        database = await AppDatabase.open(databasePath: location);
        store = CatStore(SqliteCatRepository(database));
        reminderStore = ReminderStore(SqliteReminderRepository(database));
        assistantStore = AssistantStore(SqliteAssistantRepository(database));
        await store.load();
        await reminderStore.load();
        await assistantStore.load();
        preferences = AppPreferences(database);
        expect(await preferences.hasSeenWelcome(), isTrue);
        expect(store.profile?.breed, 'Atigrado naranja');
        expect(store.profile?.photoName, photoName);
        expect(await (await photos.file(photoName)).exists(), isTrue);
        expect(store.records, hasLength(4));
        expect(store.latestWeight?.weightKg, 4.4);
        await tester.pumpWidget(
          CatCompanionApp(
            preferences: preferences,
            store: store,
            reminderStore: reminderStore,
            assistantStore: assistantStore,
            welcomeSeen: await preferences.hasSeenWelcome(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Napoleón'), findsOneWidget);
        await binding.takeScreenshot('01-inicio');
        await tapKey(tester, 'open-profile');
        await binding.takeScreenshot('02-perfil');
        await tester.tap(find.byKey(const Key('tab-1')));
        await tester.pumpAndSettle();
        await binding.takeScreenshot('03-historial');
        await tester.tap(find.byKey(const Key('filter-weight')));
        await tester.pumpAndSettle();
        expect(find.text('Peso: 4,4 kg'), findsOneWidget);
        expect(find.text('Vacuna triple felina'), findsNothing);
        await binding.takeScreenshot('04-filtro-peso');
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        store.dispose();
        reminderStore.dispose();
        assistantStore.dispose();
        await database.close();
        await deleteDatabase(location);
        await photos.remove(photoName);
      }
    },
  );
}
