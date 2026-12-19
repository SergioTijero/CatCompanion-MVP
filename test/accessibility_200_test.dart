import 'package:cat_companion/app/app.dart';
import 'package:cat_companion/app/assistant_store.dart';
import 'package:cat_companion/app/cat_store.dart';
import 'package:cat_companion/app/reminder_store.dart';
import 'package:cat_companion/core/models/assistant_models.dart';
import 'package:cat_companion/core/models/care_record.dart';
import 'package:cat_companion/core/models/care_reminder.dart';
import 'package:cat_companion/core/models/cat_profile.dart';
import 'package:cat_companion/core/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

Future<void> _tapScrollableKey(WidgetTester tester, String key) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  if (find.byType(SnackBar).evaluate().isNotEmpty) {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }
  final finder = find.byKey(Key(key));
  if (finder.evaluate().isEmpty) {
    final listScrollable = find.descendant(
      of: find.byType(ListView).last,
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(finder, 200, scrollable: listScrollable);
  }
  final rect = tester.getRect(finder);
  final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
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
}

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  testWidgets(
    '200 percent text works cleanly on reminders, permission and AI screens',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final catRepo = MemoryCatRepository()
        ..profile = const CatProfile(name: 'Napoleón', breed: 'Mestizo')
        ..records.add(
          CareRecord(
            id: 1,
            kind: CareKind.weight,
            title: 'Peso registrado',
            date: DateTime(2026, 11, 1),
            weightKg: 4.4,
          ),
        );
      final reminderRepo = MemoryReminderRepository()
        ..reminders.add(
          CareReminder(
            id: 1,
            title: 'Vacuna anual',
            kind: CareKind.vaccine,
            scheduledDate: DateTime(2026, 12, 10),
            scheduledHour: 10,
            scheduledMinute: 0,
            createdAt: DateTime(2026, 11, 1),
          ),
        );
      final notifications = MemoryNotificationService()
        ..status = NotificationPermissionStatus.notDetermined;
      final assistantEngine = MemoryAssistantEngine()
        ..availability = AssistantAvailability.deviceNotEligible;

      final catStore = CatStore(catRepo);
      final reminderStore = ReminderStore(
        reminderRepo,
        notifications: notifications,
      );
      final assistantStore = AssistantStore(
        MemoryAssistantRepository(),
        engine: assistantEngine,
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

      // Portrait and landscape checks on Home, Reminders, and Unavailable AI (Screen 12).
      for (final size in [const Size(393, 852), const Size(852, 393)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        for (final tab in ['tab-0', 'tab-2', 'tab-3']) {
          await tester.tap(find.byKey(Key(tab)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }

      tester.view.physicalSize = const Size(393, 852);
      await tester.pumpAndSettle();

      // Active AI + ContextConsentSheet at 200% in portrait and landscape
      await _tapScrollableKey(tester, 'assistant-use-guided');
      expect(tester.takeException(), isNull);
      await _tapScrollableKey(tester, 'assistant-context-button');
      expect(tester.takeException(), isNull);
      await _tapScrollableKey(tester, 'consent-apply');
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(852, 393);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Reminders permission and form at 200%
      tester.view.physicalSize = const Size(393, 852);
      await tester.tap(find.byKey(const Key('tab-2')));
      await tester.pumpAndSettle();
      await _tapScrollableKey(tester, 'reminders-open-permission');
      expect(tester.takeException(), isNull);
      await _tapScrollableKey(tester, 'permission-skip');
      await _tapScrollableKey(tester, 'add-reminder');
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(852, 393);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
