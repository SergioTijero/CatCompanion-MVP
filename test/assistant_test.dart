import 'package:cat_companion/app/app.dart';
import 'package:cat_companion/app/assistant_store.dart';
import 'package:cat_companion/app/cat_store.dart';
import 'package:cat_companion/app/reminder_store.dart';
import 'package:cat_companion/core/models/assistant_models.dart';
import 'package:cat_companion/core/models/care_record.dart';
import 'package:cat_companion/core/models/cat_profile.dart';
import 'package:cat_companion/core/services/veterinary_safety.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

Future<void> tapKey(WidgetTester tester, String key) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final finder = find.byKey(Key(key));
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<({AssistantStore assistantStore, MemoryAssistantEngine engine})>
launchAssistant(
  WidgetTester tester, {
  required AssistantAvailability availability,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(393, 852);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final catRepo = MemoryCatRepository()
    ..profile = const CatProfile(name: 'Napoleón', breed: 'Atigrado naranja')
    ..records.add(
      CareRecord(
        id: 1,
        kind: CareKind.weight,
        title: 'Peso registrado',
        date: DateTime(2026, 11, 1),
        weightKg: 4.4,
      ),
    );
  final engine = MemoryAssistantEngine()..availability = availability;
  final catStore = CatStore(catRepo);
  final reminderStore = ReminderStore(
    MemoryReminderRepository(),
    notifications: MemoryNotificationService(),
  );
  final assistantStore = AssistantStore(
    MemoryAssistantRepository(),
    engine: engine,
    clock: () => DateTime(2026, 11, 2, 12, 0),
  );
  await catStore.load();
  await reminderStore.load();
  await assistantStore.load(catId: 1);

  await tester.pumpWidget(
    CatCompanionApp(
      preferences: MemoryPreferences(),
      store: catStore,
      reminderStore: reminderStore,
      assistantStore: assistantStore,
      welcomeSeen: true,
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('tab-3')));
  await tester.pumpAndSettle();
  return (assistantStore: assistantStore, engine: engine);
}

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  testWidgets(
    'assistant shares only user-authorized context and enforces red flags',
    (tester) async {
      final env = await launchAssistant(
        tester,
        availability: AssistantAvailability.available,
      );

      expect(find.text('Sin datos compartidos'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('assistant-input')),
        '¿Qué revisar en casa?',
      );
      await tapKey(tester, 'assistant-send');

      expect(
        env.engine.lastPrompt,
        contains('no compartió datos del perfil ni del historial'),
      );
      expect(env.engine.lastPrompt, isNot(contains('Napoleón')));

      await tapKey(tester, 'assistant-context-button');
      await tapKey(tester, 'consent-profile');
      await tapKey(tester, 'consent-weight');
      await tapKey(tester, 'consent-apply');

      expect(find.text('Perfil, Último peso'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('assistant-input')),
        'Tiene dificultad para respirar',
      );
      await tapKey(tester, 'assistant-send');

      expect(env.engine.lastPrompt, contains('Napoleón'));
      expect(env.engine.lastPrompt, contains('4,40 kg'));
      expect(
        find.textContaining(VeterinarySafety.urgentVetBanner),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'unavailable Apple Foundation Models shows screen 12 and retry or guided mode',
    (tester) async {
      final env = await launchAssistant(
        tester,
        availability: AssistantAvailability.deviceNotEligible,
      );

      expect(find.text('Tu historial sigue disponible'), findsOneWidget);
      expect(
        find.text('Dispositivo no compatible con Apple Foundation Models'),
        findsOneWidget,
      );

      env.engine.availability = AssistantAvailability.available;
      await tapKey(tester, 'assistant-retry');
      expect(find.byKey(const Key('assistant-input')), findsOneWidget);
    },
  );

  testWidgets('guided fallback works when Apple model is not active', (
    tester,
  ) async {
    await launchAssistant(
      tester,
      availability: AssistantAvailability.appleIntelligenceNotEnabled,
    );

    await tapKey(tester, 'assistant-use-guided');
    expect(find.byKey(const Key('assistant-input')), findsOneWidget);

    await tapKey(tester, 'assistant-suggestion-0');
    expect(
      find.textContaining(VeterinarySafety.disclaimerFooter),
      findsOneWidget,
    );
  });
}
