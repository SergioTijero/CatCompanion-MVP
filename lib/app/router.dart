import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/storage/app_preferences.dart';
import '../features/assistant/assistant_screen.dart';
import '../features/home/home_screen.dart';
import '../features/history/history_screen.dart';
import '../features/history/record_form.dart';
import '../features/history/record_detail.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/profile_form.dart';
import '../features/reminders/notification_permission_screen.dart';
import '../features/reminders/reminder_form.dart';
import '../features/reminders/reminders_screen.dart';
import '../features/welcome/welcome_screen.dart';
import '../shared/widgets/page_content.dart';
import 'app_shell.dart';
import 'assistant_store.dart';
import 'cat_store.dart';
import 'reminder_store.dart';

GoRouter createRouter({
  required AppPreferences preferences,
  required bool welcomeSeen,
  required CatStore store,
  required ReminderStore reminderStore,
  required AssistantStore assistantStore,
}) {
  late final GoRouter router;
  router = GoRouter(
    initialLocation: welcomeSeen ? '/home' : '/welcome',
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/home'),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => WelcomeScreen(
          onContinue: () async {
            await preferences.markWelcomeSeen();
            router.go(store.profile == null ? '/home/profile/edit' : '/home');
          },
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigation) =>
            AppShell(navigation: navigation),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) =>
                    HomeScreen(store: store, reminderStore: reminderStore),
                routes: [
                  GoRoute(
                    path: 'profile',
                    builder: (_, _) => ProfileScreen(store: store),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (_, _) => ProfileForm(store: store),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (_, _) => HistoryScreen(store: store),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (_, _) => RecordForm(store: store),
                  ),
                  GoRoute(
                    path: 'record/:id',
                    builder: (_, state) => RecordDetail(
                      store: store,
                      id: int.tryParse(state.pathParameters['id'] ?? ''),
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (_, state) {
                          final id = int.tryParse(
                            state.pathParameters['id'] ?? '',
                          );
                          final record = store.records
                              .where((r) => r.id == id)
                              .firstOrNull;
                          return record == null
                              ? const PageContent(
                                  title: 'Registro no disponible',
                                  children: [
                                    Text('No encontramos este registro.'),
                                  ],
                                )
                              : RecordForm(store: store, record: record);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reminders',
                builder: (_, _) => RemindersScreen(
                  catStore: store,
                  reminderStore: reminderStore,
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (_, _) => ReminderForm(
                      catStore: store,
                      reminderStore: reminderStore,
                    ),
                  ),
                  GoRoute(
                    path: 'permission',
                    builder: (_, _) => NotificationPermissionScreen(
                      reminderStore: reminderStore,
                    ),
                  ),
                  GoRoute(
                    path: 'edit/:id',
                    builder: (_, state) {
                      final id = int.tryParse(state.pathParameters['id'] ?? '');
                      final reminder = reminderStore.reminders
                          .where((r) => r.id == id)
                          .firstOrNull;
                      return reminder == null
                          ? const PageContent(
                              title: 'Recordatorio no disponible',
                              children: [
                                Text('No encontramos este recordatorio.'),
                              ],
                            )
                          : ReminderForm(
                              catStore: store,
                              reminderStore: reminderStore,
                              reminder: reminder,
                            );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/assistant',
                builder: (_, _) => AssistantScreen(
                  assistantStore: assistantStore,
                  catStore: store,
                  reminderStore: reminderStore,
                ),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Cat Companion')),
      body: Center(
        child: FilledButton(
          onPressed: () => context.go('/home'),
          child: const Text('Volver al inicio'),
        ),
      ),
    ),
  );
  return router;
}
