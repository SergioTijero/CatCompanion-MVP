import 'package:cat_companion/app/app.dart';
import 'package:cat_companion/app/assistant_store.dart';
import 'package:cat_companion/app/cat_store.dart';
import 'package:cat_companion/app/reminder_store.dart';
import 'package:cat_companion/core/models/cat_profile.dart';
import 'package:cat_companion/core/services/notification_service.dart';
import 'package:cat_companion/features/reminders/notification_permission_screen.dart';
import 'package:cat_companion/features/reminders/reminder_form.dart';
import 'package:cat_companion/features/reminders/reminders_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

Future<void> tapKey(WidgetTester tester, String key) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<({CatStore catStore, ReminderStore reminderStore})> launchRemindersApp(
  WidgetTester tester, {
  required MemoryCatRepository catRepository,
  required MemoryReminderRepository reminderRepository,
  required MemoryNotificationService notifications,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(393, 852);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final catStore = CatStore(catRepository);
  final reminderStore = ReminderStore(
    reminderRepository,
    notifications: notifications,
    clock: () => DateTime(2026, 11, 1, 8, 0),
  );
  final assistantStore = AssistantStore(
    MemoryAssistantRepository(),
    engine: MemoryAssistantEngine(),
  );
  await catStore.load();
  await reminderStore.load();
  await assistantStore.load();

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
  await tester.tap(find.byKey(const Key('tab-2')));
  await tester.pumpAndSettle();
  return (catStore: catStore, reminderStore: reminderStore);
}

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  testWidgets('create, request permission, edit, toggle and delete reminder', (
    tester,
  ) async {
    final catRepo = MemoryCatRepository()
      ..profile = const CatProfile(name: 'Napoleón');
    final reminderRepo = MemoryReminderRepository();
    final notifications = MemoryNotificationService();

    final stores = await launchRemindersApp(
      tester,
      catRepository: catRepo,
      reminderRepository: reminderRepo,
      notifications: notifications,
    );

    expect(find.byType(RemindersScreen), findsOneWidget);
    expect(find.text('Sin avisos programados'), findsOneWidget);

    await tapKey(tester, 'add-reminder');
    expect(find.byType(ReminderForm), findsOneWidget);

    // Validation keeps user on form
    await tapKey(tester, 'reminder-save');
    expect(find.text('Escribe el título del recordatorio'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('reminder-title')),
      'Desparasitación trimestral',
    );
    await tapKey(tester, 'reminder-kind-medication');
    await tester.enterText(
      find.byKey(const Key('reminder-notes')),
      'Comprimido según pauta',
    );
    await tapKey(tester, 'reminder-save');

    // Redirects to permission screen when permission is not determined
    expect(find.byType(NotificationPermissionScreen), findsOneWidget);
    await tapKey(tester, 'permission-enable');

    expect(find.byType(RemindersScreen), findsOneWidget);
    expect(
      stores.reminderStore.permissionStatus,
      NotificationPermissionStatus.authorized,
    );
    expect(find.text('Desparasitación trimestral'), findsOneWidget);

    // Send test notification
    await tapKey(tester, 'reminder-test-notification');
    expect(notifications.testNotificationsSent, 1);

    // Toggle completed
    await tapKey(tester, 'reminder-toggle-1');
    expect(find.text('Completados'), findsOneWidget);
    expect(stores.reminderStore.completedReminders, hasLength(1));
    expect(find.text('Aviso marcado como completado.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Edit & delete
    final tile = find.text('Desparasitación trimestral');
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byType(ReminderForm), findsOneWidget);
    await tapKey(tester, 'reminder-delete');
    await tester.tap(find.byKey(const Key('reminder-delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Sin avisos programados'), findsOneWidget);
  });

  testWidgets('failed reminder write keeps form values for retry', (
    tester,
  ) async {
    final catRepo = MemoryCatRepository()
      ..profile = const CatProfile(name: 'Napoleón');
    final reminderRepo = MemoryReminderRepository()..failWrites = true;
    final notifications = MemoryNotificationService()
      ..status = NotificationPermissionStatus.authorized;

    await launchRemindersApp(
      tester,
      catRepository: catRepo,
      reminderRepository: reminderRepo,
      notifications: notifications,
    );

    await tapKey(tester, 'add-reminder');
    await tester.enterText(
      find.byKey(const Key('reminder-title')),
      'Revisión anual',
    );
    await tapKey(tester, 'reminder-save');

    expect(
      find.text(
        'No pudimos guardar el recordatorio. Tus datos siguen aquí para reintentar.',
      ),
      findsOneWidget,
    );
    expect(find.text('Revisión anual'), findsOneWidget);

    reminderRepo.failWrites = false;
    await tapKey(tester, 'reminder-save');
    expect(find.byType(RemindersScreen), findsOneWidget);
    expect(find.text('Revisión anual'), findsOneWidget);
  });
}
