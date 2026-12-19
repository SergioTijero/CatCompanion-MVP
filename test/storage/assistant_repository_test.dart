import 'dart:io';

import 'package:cat_companion/core/models/assistant_models.dart';
import 'package:cat_companion/core/models/cat_profile.dart';
import 'package:cat_companion/core/storage/app_database.dart';
import 'package:cat_companion/core/storage/assistant_repository.dart';
import 'package:cat_companion/core/storage/cat_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Directory directory;
  late String location;
  AppDatabase? database;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('cat-assistant-');
    location = path.join(directory.path, 'cat.db');
  });

  tearDown(() async {
    await database?.close();
    database = null;
    await directory.delete(recursive: true);
  });

  test(
    'persists AI messages across database reopen and supports clearing',
    () async {
      database = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: location,
      );
      await SqliteCatRepository(database!)
          .saveProfile(const CatProfile(name: 'Napoleón'));

      var repo = SqliteAssistantRepository(database!);
      final conversation = await repo.readOrCreateActiveConversation(catId: 1);
      expect(conversation.id, isNotNull);

      await repo.saveMessage(
        AssistantMessage(
          conversationId: conversation.id!,
          sender: AssistantSender.user,
          content: '¿Cómo controlar su peso?',
          sharedContextSummary: 'Perfil, Último peso',
          engine: 'apple_foundation_models',
          sentAt: DateTime(2026, 11, 2, 10, 0),
        ),
      );
      await repo.saveMessage(
        AssistantMessage(
          conversationId: conversation.id!,
          sender: AssistantSender.assistant,
          content: 'Pesa a tu gato a la misma hora y comenta cambios con tu veterinario.',
          sharedContextSummary: 'Perfil, Último peso',
          engine: 'apple_foundation_models',
          sentAt: DateTime(2026, 11, 2, 10, 1),
        ),
      );

      await database!.close();
      database = await AppDatabase.open(
        factory: databaseFactoryFfi,
        databasePath: location,
      );
      repo = SqliteAssistantRepository(database!);
      final reopenedConversation = await repo.readOrCreateActiveConversation();
      final messages = await repo.readMessages(reopenedConversation.id!);
      expect(messages, hasLength(2));
      expect(messages.first.sender, AssistantSender.user);
      expect(messages.last.sender, AssistantSender.assistant);
      expect(messages.last.sharedContextSummary, 'Perfil, Último peso');

      await repo.clearConversation(reopenedConversation.id!);
      expect(await repo.readMessages(reopenedConversation.id!), isEmpty);
    },
  );
}
