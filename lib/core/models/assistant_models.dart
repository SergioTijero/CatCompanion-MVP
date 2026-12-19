import '../formatters.dart';
import 'care_record.dart';
import 'care_reminder.dart';
import 'cat_profile.dart';

enum AssistantAvailability {
  available(
    title: 'Apple Foundation Models disponible',
    description: 'Las consultas se procesan en tu dispositivo con la arquitectura privada de Apple.',
  ),
  appleIntelligenceNotEnabled(
    title: 'Apple Intelligence no está activado',
    description: 'Activa Apple Intelligence en los ajustes del iPhone o iPad para usar el modelo del sistema.',
  ),
  modelNotReady(
    title: 'El modelo de Apple se está preparando',
    description: 'El sistema aún está descargando o preparando el modelo local. Reintenta en unos minutos.',
  ),
  deviceNotEligible(
    title: 'Dispositivo no compatible con Apple Foundation Models',
    description: 'Este iPhone, iPad o simulador no cumple los requisitos de hardware para el modelo local de Apple.',
  ),
  unsupportedOs(
    title: 'Requiere iOS 26 o superior',
    description: 'Actualiza el sistema operativo para ejecutar Apple Foundation Models en el dispositivo.',
  ),
  unavailable(
    title: 'Asistente de Apple no disponible ahora',
    description:
        'No pudimos inicializar Apple Foundation Models en este entorno.',
  );

  const AssistantAvailability({required this.title, required this.description});

  final String title;
  final String description;

  bool get isAvailable => this == available;
}

enum AssistantSender {
  user('user'),
  assistant('assistant');

  const AssistantSender(this.value);
  final String value;
}

class SharedContextScope {
  const SharedContextScope({
    this.shareProfile = false,
    this.shareWeight = false,
    this.shareHistory = false,
    this.shareReminders = false,
  });

  final bool shareProfile;
  final bool shareWeight;
  final bool shareHistory;
  final bool shareReminders;

  bool get hasAnyShared =>
      shareProfile || shareWeight || shareHistory || shareReminders;

  SharedContextScope copyWith({
    bool? shareProfile,
    bool? shareWeight,
    bool? shareHistory,
    bool? shareReminders,
  }) => SharedContextScope(
    shareProfile: shareProfile ?? this.shareProfile,
    shareWeight: shareWeight ?? this.shareWeight,
    shareHistory: shareHistory ?? this.shareHistory,
    shareReminders: shareReminders ?? this.shareReminders,
  );

  String summaryLabel() {
    final labels = <String>[
      if (shareProfile) 'Perfil',
      if (shareWeight) 'Último peso',
      if (shareHistory) 'Historial reciente',
      if (shareReminders) 'Próximos avisos',
    ];
    return labels.isEmpty ? 'Sin datos compartidos' : labels.join(', ');
  }

  String buildAuthorizedContext({
    CatProfile? profile,
    CareRecord? latestWeight,
    List<CareRecord> records = const [],
    List<CareReminder> upcomingReminders = const [],
  }) {
    final lines = <String>[];
    if (shareProfile) {
      if (profile == null) {
        lines.add('- Perfil: aún no registrado.');
      } else {
        final details = <String>[
          'nombre ${profile.name}',
          if (profile.breed.trim().isNotEmpty) 'raza ${profile.breed.trim()}',
          if (profile.birthDate != null)
            'nacimiento aproximado ${formatDate(profile.birthDate!)}',
        ];
        lines.add('- Perfil del gato: ${details.join(', ')}.');
      }
    }
    if (shareWeight) {
      if (latestWeight == null || latestWeight.weightKg == null) {
        lines.add('- Último peso: sin registros todavía.');
      } else {
        lines.add(
          '- Último peso: ${latestWeight.weightKg!.toStringAsFixed(2).replaceAll('.', ',')} kg (${formatDate(latestWeight.date)}).',
        );
      }
    }
    if (shareHistory) {
      final recent = records.take(5).toList();
      if (recent.isEmpty) {
        lines.add('- Historial reciente: sin registros.');
      } else {
        final formatted = recent
            .map((r) => '${r.kind.label}: ${r.title} (${formatDate(r.date)})')
            .join('; ');
        lines.add('- Historial reciente (máx. 5): $formatted.');
      }
    }
    if (shareReminders) {
      final next = upcomingReminders.take(3).toList();
      if (next.isEmpty) {
        lines.add('- Próximos avisos: ninguno programado.');
      } else {
        final formatted = next
            .map(
              (r) =>
                  '${r.title} (${formatReminderSchedule(r.scheduledDate, r.scheduledHour, r.scheduledMinute)})',
            )
            .join('; ');
        lines.add('- Próximos avisos: $formatted.');
      }
    }
    return lines.join('\n');
  }
}

class AssistantConversation {
  const AssistantConversation({
    this.id,
    this.catId,
    required this.title,
    required this.createdAt,
  });

  final int? id;
  final int? catId;
  final String title;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'cat_id': catId,
    'title': title.trim(),
    'created_at': createdAt.toIso8601String(),
  };

  factory AssistantConversation.fromMap(Map<String, Object?> row) =>
      AssistantConversation(
        id: row['id'] as int,
        catId: row['cat_id'] as int?,
        title: row['title'] as String,
        createdAt: DateTime.parse(row['created_at'] as String),
      );
}

class AssistantMessage {
  const AssistantMessage({
    this.id,
    required this.conversationId,
    required this.sender,
    required this.content,
    this.sharedContextSummary = '',
    this.engine = 'apple_foundation_models',
    required this.sentAt,
  });

  final int? id;
  final int conversationId;
  final AssistantSender sender;
  final String content;
  final String sharedContextSummary;
  final String engine;
  final DateTime sentAt;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'conversation_id': conversationId,
    'sender': sender.value,
    'content': content.trim(),
    'shared_context_summary': sharedContextSummary.trim(),
    'engine': engine,
    'sent_at': sentAt.toIso8601String(),
  };

  factory AssistantMessage.fromMap(Map<String, Object?> row) =>
      AssistantMessage(
        id: row['id'] as int,
        conversationId: row['conversation_id'] as int,
        sender: AssistantSender.values.firstWhere(
          (s) => s.value == row['sender'],
        ),
        content: row['content'] as String,
        sharedContextSummary: row['shared_context_summary'] as String,
        engine: row['engine'] as String,
        sentAt: DateTime.parse(row['sent_at'] as String),
      );
}
