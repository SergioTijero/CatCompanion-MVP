import '../models/assistant_models.dart';
import 'app_database.dart';

abstract interface class AssistantRepository {
  Future<AssistantConversation> readOrCreateActiveConversation({int? catId});
  Future<List<AssistantMessage>> readMessages(int conversationId);
  Future<AssistantMessage> saveMessage(AssistantMessage message);
  Future<void> clearConversation(int conversationId);
}

class SqliteAssistantRepository implements AssistantRepository {
  SqliteAssistantRepository(this.database);
  final AppDatabase database;

  @override
  Future<AssistantConversation> readOrCreateActiveConversation({
    int? catId,
  }) async {
    final rows = await database.connection.query(
      'ai_conversations',
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isNotEmpty) {
      return AssistantConversation.fromMap(rows.single);
    }
    final created = AssistantConversation(
      catId: catId,
      title: 'Consulta de cuidado felino',
      createdAt: DateTime.now(),
    );
    final row = created.toMap();
    row['id'] = await database.connection.insert('ai_conversations', row);
    return AssistantConversation.fromMap(row);
  }

  @override
  Future<List<AssistantMessage>> readMessages(int conversationId) async {
    final rows = await database.connection.query(
      'ai_messages',
      where: 'conversation_id = ?',
      whereArgs: [conversationId],
      orderBy: 'sent_at ASC, id ASC',
    );
    return rows.map(AssistantMessage.fromMap).toList();
  }

  @override
  Future<AssistantMessage> saveMessage(AssistantMessage message) async {
    if (message.content.trim().isEmpty ||
        message.content.trim().length > 4000) {
      throw ArgumentError('Mensaje inválido');
    }
    final row = message.toMap();
    row['id'] = await database.connection.insert('ai_messages', row);
    return AssistantMessage.fromMap(row);
  }

  @override
  Future<void> clearConversation(int conversationId) async {
    await database.connection.delete(
      'ai_messages',
      where: 'conversation_id = ?',
      whereArgs: [conversationId],
    );
  }
}
