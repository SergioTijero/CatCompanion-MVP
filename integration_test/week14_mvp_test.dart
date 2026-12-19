import 'dart:io';

import 'package:cat_companion/app/app.dart';
import 'package:cat_companion/app/app_shell.dart';
import 'package:cat_companion/app/assistant_store.dart';
import 'package:cat_companion/app/cat_store.dart';
import 'package:cat_companion/app/reminder_store.dart';
import 'package:cat_companion/core/models/assistant_models.dart';
import 'package:cat_companion/core/models/cat_profile.dart';
import 'package:cat_companion/core/services/assistant_service.dart';
import 'package:cat_companion/core/services/veterinary_safety.dart';
import 'package:cat_companion/core/storage/app_database.dart';
import 'package:cat_companion/core/storage/app_preferences.dart';
import 'package:cat_companion/core/storage/assistant_repository.dart';
import 'package:cat_companion/core/storage/cat_repository.dart';
import 'package:cat_companion/core/storage/profile_photos.dart';
import 'package:cat_companion/core/storage/reminder_repository.dart';
import 'package:cat_companion/features/assistant/assistant_screen.dart';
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

  Future<void> clearSnackBars(WidgetTester tester) async {
    final shellFinder = find.byType(AppShell);
    if (shellFinder.evaluate().isNotEmpty) {
      ScaffoldMessenger.of(tester.element(shellFinder.first)).clearSnackBars();
      await tester.pumpAndSettle();
    }
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final hadKeyboard = tester.view.viewInsets.bottom > 0;
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await clearSnackBars(tester);
    for (var i = 0; i < 30 && tester.view.viewInsets.bottom > 0; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (hadKeyboard) {
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }
    final finder = find.byKey(Key(key));
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        250,
        scrollable: find.byType(Scrollable).last,
      );
    }
    final rect = tester.getRect(finder);
    final height =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    if (rect.top < 0) {
      await Scrollable.ensureVisible(
        finder.evaluate().single,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    } else if (rect.bottom > height - 80) {
      await Scrollable.ensureVisible(
        finder.evaluate().single,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    }
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
    for (
      var i = 0;
      i < 100 &&
          (find.text('Guardando…').evaluate().isNotEmpty ||
              find.text('Preparando orientación…').evaluate().isNotEmpty);
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  testWidgets(
    'week14 mvp end-to-end: profile, history, reminders, AI consent and persistence',
    (tester) async {
      final location = path.join(
        await getDatabasesPath(),
        'week14_mvp_integration.db',
      );
      await deleteDatabase(location);
      var database = await AppDatabase.open(databasePath: location);
      var catStore = CatStore(SqliteCatRepository(database));
      var reminderStore = ReminderStore(SqliteReminderRepository(database));
      var assistantStore = AssistantStore(SqliteAssistantRepository(database));
      String? photoName;
      final photos = ProfilePhotos();

      try {
        await catStore.load();
        await reminderStore.load();
        await assistantStore.load();
        var preferences = AppPreferences(database);

        await tester.pumpWidget(
          CatCompanionApp(
            preferences: preferences,
            store: catStore,
            reminderStore: reminderStore,
            assistantStore: assistantStore,
            welcomeSeen: false,
          ),
        );
        await tester.pumpAndSettle();

        // 1. Bienvenida y perfil con foto local real.
        await tapKey(tester, 'welcome-continue');
        await tester.enterText(
          find.byKey(const Key('profile-name')),
          'Napoleón',
        );
        await tester.enterText(
          find.byKey(const Key('profile-breed')),
          'Atigrado naranja',
        );
        await tapKey(tester, 'profile-save');
        expect(find.byType(HomeScreen), findsOneWidget);

        final photoData = await rootBundle.load('assets/images/napoleon.jpeg');
        final source = File(
          path.join(
            (await getTemporaryDirectory()).path,
            'week14_selected.jpg',
          ),
        );
        await source.writeAsBytes(photoData.buffer.asUint8List());
        photoName = await photos.importPhoto(XFile(source.path));
        await source.delete();
        await catStore.saveProfile(
          CatProfile(
            name: 'Napoleón',
            birthDate: DateTime(2022, 4, 15),
            breed: 'Atigrado naranja',
            photoName: photoName,
          ),
        );
        await tester.pumpAndSettle();

        // 2. Cuatro tipos de cuidado e historial.
        await tapKey(tester, 'home-add-record');
        await tester.enterText(find.byKey(const Key('record-weight')), '4,4');
        await tapKey(tester, 'record-save');
        for (final item in [
          ('vaccine', 'Vacuna triple felina'),
          ('medication', 'Desparasitante interno'),
          ('event', 'Revisión general'),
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
            'Registro verificado (${item.$1})',
          );
          await tapKey(tester, 'record-save');
        }
        await clearSnackBars(tester);
        await binding.takeScreenshot('08-historial');

        // 3. Recordatorios (captura formulario nuevo aviso, permiso iOS y lista).
        await tester.tap(find.byKey(const Key('tab-2')));
        await tester.pumpAndSettle();
        await tapKey(tester, 'add-reminder');
        await tester.enterText(
          find.byKey(const Key('reminder-title')),
          'Refuerzo vacuna anual',
        );
        await tester.enterText(
          find.byKey(const Key('reminder-notes')),
          'Llevar cartilla sanitaria',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await binding.takeScreenshot('03-nuevo-aviso');
        await tapKey(tester, 'reminder-save');

        // Pantalla 11: permiso de avisos (evitamos alert nativo bloqueante en runner).
        if (find.byKey(const Key('permission-enable')).evaluate().isNotEmpty) {
          await clearSnackBars(tester);
          await binding.takeScreenshot('04-permiso-avisos');
          await tapKey(tester, 'permission-skip');
        }

        // Segundo recordatorio marcado como completado para mostrar ambas secciones.
        await tapKey(tester, 'add-reminder');
        await tester.enterText(
          find.byKey(const Key('reminder-title')),
          'Control de peso mensual',
        );
        await tapKey(tester, 'reminder-kind-weight');
        await tapKey(tester, 'reminder-notify');
        await tapKey(tester, 'reminder-save');
        await tapKey(tester, 'reminder-toggle-2');
        await clearSnackBars(tester);
        await binding.takeScreenshot('02-recordatorios');

        // 4. Inicio integrado con Próxima tarea y acciones rápidas.
        await tester.tap(find.byKey(const Key('tab-0')));
        await tester.pumpAndSettle();
        await clearSnackBars(tester);
        await binding.takeScreenshot('01-inicio-mvp');

        // 5. Asistente IA: estado real Apple Foundation Models en simulador + consentimiento.
        await tester.tap(find.byKey(const Key('tab-3')));
        await tester.pumpAndSettle();
        await clearSnackBars(tester);
        debugPrint(
          'Assistant availability=${assistantStore.availability}, isReady=${assistantStore.isReadyToChat}',
        );
        var capturedUnavailableScreen = false;
        if (!assistantStore.isReadyToChat) {
          capturedUnavailableScreen = true;
          await binding.takeScreenshot('05-ia-no-disponible');
          await tapKey(tester, 'assistant-use-guided');
        }

        // Capturar hoja de consentimiento de contexto compartido.
        await tapKey(tester, 'assistant-context-button');
        await tapKey(tester, 'consent-profile');
        await tapKey(tester, 'consent-weight');
        await clearSnackBars(tester);
        await binding.takeScreenshot('07-contexto-ia');
        await tapKey(tester, 'consent-apply');

        await tester.enterText(
          find.byKey(const Key('assistant-input')),
          '¿Cómo controlar su peso en casa?',
        );
        await tapKey(tester, 'assistant-send');
        for (var i = 0; i < 600 && assistantStore.isSending; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pumpAndSettle();
        debugPrint(
          'After 1st AI msg: count=${assistantStore.messages.length}, error=${assistantStore.error}',
        );

        // Si el simulador reporta .available pero el runtime de inferencia no responde,
        // activamos orientación básica local desde el botón de recuperación.
        if (assistantStore.error != null && !assistantStore.useGuidedFallback) {
          await tapKey(tester, 'assistant-fallback-after-error');
          await tester.enterText(
            find.byKey(const Key('assistant-input')),
            '¿Cómo controlar su peso en casa?',
          );
          await tapKey(tester, 'assistant-send');
          for (var i = 0; i < 100 && assistantStore.isSending; i++) {
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.pumpAndSettle();
        }
        await clearSnackBars(tester);
        await binding.takeScreenshot('06-asistente-ia');

        await tester.enterText(
          find.byKey(const Key('assistant-input')),
          'Tiene dificultad para respirar',
        );
        await tester.pumpAndSettle();
        await tapKey(tester, 'assistant-send');
        for (var i = 0; i < 600 && assistantStore.isSending; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pumpAndSettle();
        if (assistantStore.messages.length < 4) {
          await tester.tap(find.byKey(const Key('assistant-input')));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const Key('assistant-input')),
            'Tiene dificultad para respirar',
          );
          await tester.testTextInput.receiveAction(TextInputAction.send);
          for (var i = 0; i < 600 && assistantStore.isSending; i++) {
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.pumpAndSettle();
        }
        debugPrint(
          'After 2nd AI msg: count=${assistantStore.messages.length}, error=${assistantStore.error}',
        );
        final urgentFinder = find.textContaining(
          VeterinarySafety.urgentVetBanner,
        );
        if (urgentFinder.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            urgentFinder,
            200,
            scrollable: find
                .descendant(
                  of: find.byType(AssistantScreen),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
        }
        expect(urgentFinder, findsOneWidget);

        if (!capturedUnavailableScreen) {
          final previewAssistant = AssistantStore(
            SqliteAssistantRepository(database),
            engine: _UnavailablePreviewEngine(),
          );
          await previewAssistant.load(catId: 1);
          await tester.pumpWidget(
            CatCompanionApp(
              key: const ValueKey('unavailable-preview'),
              preferences: preferences,
              store: catStore,
              reminderStore: reminderStore,
              assistantStore: previewAssistant,
              welcomeSeen: true,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('tab-3')));
          await tester.pumpAndSettle();
          await clearSnackBars(tester);
          await binding.takeScreenshot('05-ia-no-disponible');
          previewAssistant.dispose();
        }

        // 6. Cierre y reapertura real de SQLite verificando persistencia completa.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        catStore.dispose();
        reminderStore.dispose();
        assistantStore.dispose();
        await database.close();

        database = await AppDatabase.open(databasePath: location);
        catStore = CatStore(SqliteCatRepository(database));
        reminderStore = ReminderStore(SqliteReminderRepository(database));
        assistantStore = AssistantStore(SqliteAssistantRepository(database));
        await catStore.load();
        await reminderStore.load();
        await assistantStore.load(catId: 1);
        preferences = AppPreferences(database);

        expect(await preferences.hasSeenWelcome(), isTrue);
        expect(catStore.profile?.name, 'Napoleón');
        expect(catStore.profile?.photoName, photoName);
        expect(catStore.records, hasLength(4));
        expect(reminderStore.upcomingReminders, hasLength(1));
        expect(reminderStore.completedReminders, hasLength(1));
        expect(assistantStore.messages, hasLength(4));
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        catStore.dispose();
        reminderStore.dispose();
        assistantStore.dispose();
        await database.close();
        await deleteDatabase(location);
        await photos.remove(photoName);
      }
    },
  );
}

class _UnavailablePreviewEngine implements AssistantEngine {
  @override
  Future<AssistantAvailability> checkAvailability() async =>
      AssistantAvailability.appleIntelligenceNotEnabled;

  @override
  Future<String> generateReply({
    required String instructions,
    required String prompt,
  }) => throw UnimplementedError();
}
