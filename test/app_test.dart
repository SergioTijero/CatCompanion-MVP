import 'package:cat_companion/app/app.dart';
import 'package:cat_companion/app/assistant_store.dart';
import 'package:cat_companion/app/cat_store.dart';
import 'package:cat_companion/app/reminder_store.dart';
import 'package:cat_companion/core/models/cat_profile.dart';
import 'package:cat_companion/core/models/care_record.dart';
import 'package:cat_companion/core/services/notification_service.dart';
import 'package:cat_companion/features/assistant/assistant_screen.dart';
import 'package:cat_companion/features/home/home_screen.dart';
import 'package:cat_companion/features/history/history_screen.dart';
import 'package:cat_companion/features/profile/profile_form.dart';
import 'package:cat_companion/features/profile/profile_screen.dart';
import 'package:cat_companion/features/reminders/reminders_screen.dart';
import 'package:cat_companion/features/welcome/welcome_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

Future<CatStore> launch(
  WidgetTester tester,
  MemoryPreferences preferences,
  MemoryCatRepository repository, {
  MemoryReminderRepository? reminderRepository,
  MemoryNotificationService? notificationService,
  MemoryAssistantRepository? assistantRepository,
  MemoryAssistantEngine? assistantEngine,
  bool welcomeSeen = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(393, 852);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final store = CatStore(repository);
  final reminderStore = ReminderStore(
    reminderRepository ?? MemoryReminderRepository(),
    notifications: notificationService ?? MemoryNotificationService(),
  );
  final assistantStore = AssistantStore(
    assistantRepository ?? MemoryAssistantRepository(),
    engine: assistantEngine ?? MemoryAssistantEngine(),
  );
  await store.load();
  await reminderStore.load();
  await assistantStore.load();
  await tester.pumpWidget(
    CatCompanionApp(
      preferences: preferences,
      store: store,
      reminderStore: reminderStore,
      assistantStore: assistantStore,
      welcomeSeen: welcomeSeen,
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

Future<void> tapKey(WidgetTester tester, String key) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  if (find.byType(SnackBar).evaluate().isNotEmpty) {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }
  for (var i = 0; i < 30 && tester.view.viewInsets.bottom > 0; i++) {
    await tester.pump(const Duration(milliseconds: 100));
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
  testWidgets('birth and history dates include the year', (tester) async {
    final repository = MemoryCatRepository()
      ..profile = CatProfile(
        name: 'Napoleón',
        birthDate: DateTime(2022, 4, 15),
      );
    repository.records.add(
      CareRecord(
        id: 1,
        kind: CareKind.weight,
        title: 'Peso registrado',
        date: DateTime(2025, 10, 1),
        weightKg: 4.2,
      ),
    );
    await launch(tester, MemoryPreferences(), repository);
    await tapKey(tester, 'open-profile');
    expect(find.textContaining('2022'), findsOneWidget);
    expect(find.textContaining('2025'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tab-1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('2025'), findsOneWidget);
  });
  testWidgets(
    'first use creates a validated profile and editing updates home',
    (tester) async {
      final preferences = MemoryPreferences();
      final repository = MemoryCatRepository();
      await launch(tester, preferences, repository, welcomeSeen: false);
      await tapKey(tester, 'welcome-continue');
      expect(preferences.seen, isTrue);
      expect(find.byType(ProfileForm), findsOneWidget);
      await tapKey(tester, 'profile-save');
      expect(find.text('Ingresa el nombre de tu gato'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('profile-name')), 'Napoleón');
      await tester.enterText(find.byKey(const Key('profile-breed')), 'Mestizo');
      await tapKey(tester, 'profile-save');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(repository.profile?.name, 'Napoleón');
      await tapKey(tester, 'open-profile');
      await tapKey(tester, 'profile-edit');
      await tester.enterText(find.byKey(const Key('profile-name')), 'Napo');
      await tapKey(tester, 'profile-save');
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Napo'), findsOneWidget);
      expect(repository.profile?.breed, 'Mestizo');
      await tester.tap(find.byKey(const Key('tab-0')));
      await tester.pumpAndSettle();
      expect(find.text('Napo'), findsOneWidget);
    },
  );

  testWidgets(
    'welcome write failure can retry without losing the first-use route',
    (tester) async {
      final preferences = MemoryPreferences()..failWrites = true;
      await launch(
        tester,
        preferences,
        MemoryCatRepository(),
        welcomeSeen: false,
      );
      await tapKey(tester, 'welcome-continue');
      expect(
        find.text('No pudimos guardar tu preferencia. Inténtalo otra vez.'),
        findsOneWidget,
      );
      expect(find.byType(WelcomeScreen), findsOneWidget);
      preferences.failWrites = false;
      await tapKey(tester, 'welcome-continue');
      expect(find.byType(ProfileForm), findsOneWidget);
    },
  );

  testWidgets('tabs preserve their branch and reselect home resets the stack', (
    tester,
  ) async {
    await launch(tester, MemoryPreferences(), MemoryCatRepository());
    await tapKey(tester, 'open-profile');
    expect(find.byType(ProfileScreen), findsOneWidget);
    for (final section in [
      (1, HistoryScreen),
      (2, RemindersScreen),
      (3, AssistantScreen),
    ]) {
      await tester.tap(find.byKey(Key('tab-${section.$1}')));
      await tester.pumpAndSettle();
      expect(find.byType(section.$2), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('tab-0')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('tab-0')));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('all care kinds can be recorded, filtered, read and edited', (
    tester,
  ) async {
    final repository = MemoryCatRepository()
      ..profile = const CatProfile(name: 'Napoleón');
    final store = await launch(tester, MemoryPreferences(), repository);
    await tapKey(tester, 'home-add-record');
    await tester.enterText(find.byKey(const Key('record-weight')), '-1');
    await tapKey(tester, 'record-save');
    expect(find.text('Ingresa un peso mayor que cero'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('record-weight')), '4,2');
    await tapKey(tester, 'record-save');
    expect(find.text('Peso: 4,2 kg'), findsOneWidget);
    for (final item in [
      ('vaccine', 'Vacuna triple felina'),
      ('medication', 'Medicación indicada'),
      ('event', 'Visita de control'),
    ]) {
      await tapKey(tester, 'add-record');
      await tester.tap(find.byKey(Key('kind-${item.$1}')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('record-title')), item.$2);
      await tester.enterText(
        find.byKey(const Key('record-notes')),
        'Nota de ${item.$1}',
      );
      await tapKey(tester, 'record-save');
      expect(find.text(item.$2), findsOneWidget);
    }
    expect(store.records, hasLength(4));
    await tester.tap(find.byKey(const Key('filter-weight')));
    await tester.pumpAndSettle();
    expect(find.text('Peso: 4,2 kg'), findsOneWidget);
    expect(find.text('Vacuna triple felina'), findsNothing);
    await tester.tap(find.byKey(const Key('filter-vaccine')));
    await tester.pumpAndSettle();
    expect(find.text('Vacuna triple felina'), findsOneWidget);
    expect(find.text('Peso: 4,2 kg'), findsNothing);
    await tester.tap(find.byKey(const Key('record-2')));
    await tester.pumpAndSettle();
    expect(find.text('Nota de vaccine'), findsOneWidget);
    await tapKey(tester, 'edit-record');
    await tester.enterText(
      find.byKey(const Key('record-title')),
      'Vacuna revisada',
    );
    await tapKey(tester, 'record-save');
    expect(find.text('Vacuna revisada'), findsOneWidget);
    expect(store.records, hasLength(4));
  });

  testWidgets('failed profile save keeps entered values for retry', (
    tester,
  ) async {
    final repository = MemoryCatRepository()..failWrites = true;
    await launch(tester, MemoryPreferences(), repository);
    await tapKey(tester, 'home-create-profile');
    await tester.enterText(find.byKey(const Key('profile-name')), 'Napoleón');
    await tapKey(tester, 'profile-save');
    expect(
      find.text(
        'No pudimos guardar el perfil. Tus cambios siguen aquí para reintentar.',
      ),
      findsOneWidget,
    );
    expect(find.text('Napoleón'), findsOneWidget);
    repository.failWrites = false;
    await tapKey(tester, 'profile-save');
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('200 percent text works in portrait, landscape and forms', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = MemoryCatRepository()
      ..profile = const CatProfile(name: 'Napoleón');
    await launch(tester, MemoryPreferences(), repository);
    for (final size in [const Size(393, 852), const Size(852, 393)]) {
      tester.view.physicalSize = size;
      for (var index = 0; index < 4; index++) {
        await tester.tap(find.byKey(Key('tab-$index')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
    tester.view.physicalSize = const Size(393, 852);
    await tester.tap(find.byKey(const Key('tab-0')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'open-profile');
    await tapKey(tester, 'profile-edit');
    await tapKey(tester, 'profile-save');
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('tab-0')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'home-add-record');
    await tester.enterText(find.byKey(const Key('record-weight')), '4,5');
    await tapKey(tester, 'record-save');
    expect(tester.takeException(), isNull);
    expect(find.byType(HistoryScreen), findsOneWidget);
  });

  testWidgets('home shows next reminder, quick action and completes task', (
    tester,
  ) async {
    final repository = MemoryCatRepository()
      ..profile = const CatProfile(name: 'Napoleón');
    final reminderRepo = MemoryReminderRepository();
    final notifications = MemoryNotificationService()
      ..status = NotificationPermissionStatus.authorized;
    await launch(
      tester,
      MemoryPreferences(),
      repository,
      reminderRepository: reminderRepo,
      notificationService: notifications,
    );

    expect(find.text('Sin avisos próximos'), findsOneWidget);
    await tapKey(tester, 'home-add-reminder');
    await tester.enterText(
      find.byKey(const Key('reminder-title')),
      'Control veterinario',
    );
    await tapKey(tester, 'reminder-save');
    expect(reminderRepo.reminders, hasLength(1));
    await tester.tap(find.byKey(const Key('tab-0')));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    expect(find.byKey(const Key('home-next-reminder')), findsOneWidget);
    expect(find.text('Control veterinario'), findsOneWidget);

    await tapKey(tester, 'home-next-reminder-complete');
    expect(find.text('Sin avisos próximos'), findsOneWidget);
  });
}
