import 'package:flutter/services.dart';

import '../models/assistant_models.dart';

abstract interface class AssistantEngine {
  Future<AssistantAvailability> checkAvailability();
  Future<String> generateReply({
    required String instructions,
    required String prompt,
  });
}

class AppleFoundationAssistantEngine implements AssistantEngine {
  static const _channel = MethodChannel(
    'com.sergiotijero.catCompanion/assistant',
  );

  @override
  Future<AssistantAvailability> checkAvailability() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'checkAvailability',
      );
      final status = result?['status'] as String?;
      return switch (status) {
        'available' => AssistantAvailability.available,
        'apple_intelligence_not_enabled' =>
          AssistantAvailability.appleIntelligenceNotEnabled,
        'model_not_ready' => AssistantAvailability.modelNotReady,
        'device_not_eligible' => AssistantAvailability.deviceNotEligible,
        'unsupported_os' => AssistantAvailability.unsupportedOs,
        _ => AssistantAvailability.unavailable,
      };
    } on MissingPluginException {
      return AssistantAvailability.unavailable;
    }
  }

  @override
  Future<String> generateReply({
    required String instructions,
    required String prompt,
  }) async {
    final result = await _channel.invokeMapMethod<String, dynamic>('respond', {
      'instructions': instructions,
      'prompt': prompt,
    });
    final content = (result?['content'] as String?)?.trim() ?? '';
    if (content.isEmpty) {
      throw StateError('Respuesta vacía de Apple Foundation Models');
    }
    return content;
  }
}
