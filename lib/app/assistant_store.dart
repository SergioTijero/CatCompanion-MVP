import 'package:flutter/foundation.dart';

import '../core/models/assistant_models.dart';
import '../core/models/care_record.dart';
import '../core/models/care_reminder.dart';
import '../core/models/cat_profile.dart';
import '../core/services/assistant_service.dart';
import '../core/services/veterinary_safety.dart';
import '../core/storage/assistant_repository.dart';

class AssistantStore extends ChangeNotifier {
  AssistantStore(
    this.repository, {
    AssistantEngine? engine,
    DateTime Function()? clock,
  }) : engine = engine ?? AppleFoundationAssistantEngine(),
       _clock = clock ?? DateTime.now;

  final AssistantRepository repository;
  final AssistantEngine engine;
  final DateTime Function() _clock;

  AssistantConversation? _conversation;
  List<AssistantMessage> _messages = [];
  AssistantAvailability _availability = AssistantAvailability.unavailable;
  SharedContextScope _contextScope = const SharedContextScope();
  bool _useGuidedFallback = false;
  bool _isChecking = false;
  bool _isSending = false;
  String? _error;

  List<AssistantMessage> get messages => List.unmodifiable(_messages);
  AssistantAvailability get availability => _availability;
  SharedContextScope get contextScope => _contextScope;
  bool get useGuidedFallback => _useGuidedFallback;
  bool get isChecking => _isChecking;
  bool get isSending => _isSending;
  String? get error => _error;
  bool get isReadyToChat => _availability.isAvailable || _useGuidedFallback;

  Future<void> load({int? catId}) async {
    _conversation = await repository.readOrCreateActiveConversation(
      catId: catId,
    );
    _messages = await repository.readMessages(_conversation!.id!);
    _availability = await engine.checkAvailability();
    notifyListeners();
  }

  Future<void> checkAvailability() async {
    _isChecking = true;
    _error = null;
    notifyListeners();
    try {
      _availability = await engine.checkAvailability();
      if (_availability.isAvailable) {
        _useGuidedFallback = false;
      }
    } catch (_) {
      _availability = AssistantAvailability.unavailable;
    } finally {
      _isChecking = false;
      notifyListeners();
    }
  }

  void updateContextScope(SharedContextScope nextScope) {
    _contextScope = nextScope;
    notifyListeners();
  }

  void setGuidedFallback(bool enabled) {
    _useGuidedFallback = enabled;
    _error = null;
    notifyListeners();
  }

  Future<bool> sendMessage(
    String rawQuestion, {
    CatProfile? profile,
    CareRecord? latestWeight,
    List<CareRecord> records = const [],
    List<CareReminder> upcomingReminders = const [],
  }) async {
    final question = rawQuestion.trim();
    if (question.isEmpty || _isSending) return false;
    final conversation =
        _conversation ?? await repository.readOrCreateActiveConversation();
    _conversation = conversation;
    final conversationId = conversation.id!;

    final authorizedContext = _contextScope.buildAuthorizedContext(
      profile: profile,
      latestWeight: latestWeight,
      records: records,
      upcomingReminders: upcomingReminders,
    );
    final summary = _contextScope.summaryLabel();
    final activeEngine = (_availability.isAvailable && !_useGuidedFallback)
        ? 'apple_foundation_models'
        : 'guided_local';

    _isSending = true;
    _error = null;
    notifyListeners();

    try {
      final hasRedFlags = VeterinarySafety.detectRedFlags(question);
      final asksDiagnosis = VeterinarySafety.requestsDiagnosisOrDosage(
        question,
      );

      late final String replyText;
      if (_availability.isAvailable && !_useGuidedFallback) {
        final prompt = VeterinarySafety.composePrompt(
          question: question,
          authorizedContext: authorizedContext,
        );
        final rawReply = await engine.generateReply(
          instructions: VeterinarySafety.systemInstructions,
          prompt: prompt,
        );
        replyText = VeterinarySafety.enforceSafety(
          rawReply,
          hasRedFlags: hasRedFlags,
          asksDiagnosisOrDosage: asksDiagnosis,
        );
      } else if (_useGuidedFallback) {
        replyText = VeterinarySafety.buildGuidedLocalReply(
          question: question,
          authorizedContext: authorizedContext,
        );
      } else {
        throw StateError('El asistente no está disponible.');
      }

      final userMessage = await repository.saveMessage(
        AssistantMessage(
          conversationId: conversationId,
          sender: AssistantSender.user,
          content: question,
          sharedContextSummary: summary,
          engine: activeEngine,
          sentAt: _clock(),
        ),
      );
      final assistantMessage = await repository.saveMessage(
        AssistantMessage(
          conversationId: conversationId,
          sender: AssistantSender.assistant,
          content: replyText,
          sharedContextSummary: summary,
          engine: activeEngine,
          sentAt: _clock(),
        ),
      );
      _messages = [..._messages, userMessage, assistantMessage];
      _isSending = false;
      notifyListeners();
      return true;
    } catch (_) {
      _isSending = false;
      _error = 'No pudimos generar la respuesta ahora. Puedes reintentar o revisar tu conexión y modelo.';
      notifyListeners();
      return false;
    }
  }

  Future<void> clearConversation() async {
    final id = _conversation?.id;
    if (id == null) return;
    await repository.clearConversation(id);
    _messages = [];
    _error = null;
    notifyListeners();
  }
}
