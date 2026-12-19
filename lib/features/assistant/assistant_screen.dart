import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/assistant_store.dart';
import '../../app/cat_store.dart';
import '../../app/reminder_store.dart';
import '../../core/models/assistant_models.dart';
import '../../core/services/veterinary_safety.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/form_components.dart';
import '../../shared/widgets/page_content.dart';
import 'context_consent_sheet.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({
    required this.assistantStore,
    required this.catStore,
    required this.reminderStore,
    super.key,
  });

  final AssistantStore assistantStore;
  final CatStore catStore;
  final ReminderStore reminderStore;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scrollController = ScrollController();

  static const _suggestions = [
    '¿Qué observar antes de ir al veterinario?',
    '¿Cómo llevar control del peso en casa?',
    '¿Qué señales requieren atención urgente?',
  ];

  @override
  void dispose() {
    _input.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openConsentSheet() async {
    final result = await showModalBottomSheet<SharedContextScope>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ContextConsentSheet(
        initialScope: widget.assistantStore.contextScope,
        catStore: widget.catStore,
        reminderStore: widget.reminderStore,
      ),
    );
    if (result != null && mounted) {
      widget.assistantStore.updateContextScope(result);
    }
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || widget.assistantStore.isSending) return;
    if (preset == null) _input.clear();
    FocusScope.of(context).unfocus();
    final sent = await widget.assistantStore.sendMessage(
      text,
      profile: widget.catStore.profile,
      latestWeight: widget.catStore.latestWeight,
      records: widget.catStore.records,
      upcomingReminders: widget.reminderStore.upcomingReminders,
    );
    if (!sent && preset == null && mounted) {
      _input.text = text;
    }
    if (mounted && _scrollController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Limpiar conversación'),
        content: const Text(
          'Se borrarán los mensajes guardados de este chat en tu dispositivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            key: const Key('assistant-clear-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Limpiar'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await widget.assistantStore.clearConversation();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      widget.assistantStore,
      widget.catStore,
      widget.reminderStore,
    ]),
    builder: (context, _) {
      final store = widget.assistantStore;
      if (!store.isReadyToChat) {
        return _UnavailableView(
          availability: store.availability,
          isChecking: store.isChecking,
          onRetry: store.checkAvailability,
          onEnableGuided: () => store.setGuidedFallback(true),
        );
      }

      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      controller: _scrollController,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  'Asistente IA',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                              ),
                            ),
                            if (store.messages.isNotEmpty)
                              TextButton(
                                key: const Key('assistant-clear'),
                                onPressed: store.isSending
                                    ? null
                                    : _confirmClear,
                                child: const Text('Limpiar'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _MedicalDisclaimerBanner(
                          isAppleFoundation: store.availability.isAvailable,
                        ),
                        const SizedBox(height: 12),
                        _ContextConsentCard(
                          summary: store.contextScope.summaryLabel(),
                          hasAny: store.contextScope.hasAnyShared,
                          onEdit: _openConsentSheet,
                        ),
                        const SizedBox(height: 16),
                        if (store.messages.isEmpty) ...[
                          Text(
                            'Consultas frecuentes',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (var i = 0; i < _suggestions.length; i++)
                                ActionChip(
                                  key: Key('assistant-suggestion-$i'),
                                  label: Text(_suggestions[i]),
                                  onPressed: store.isSending
                                      ? null
                                      : () => _send(_suggestions[i]),
                                ),
                            ],
                          ),
                        ] else ...[
                          for (final message in store.messages)
                            _MessageBubble(message: message),
                        ],
                        if (store.isSending) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  semanticsLabel: 'Preparando orientación',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Preparando orientación…',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (store.error != null) ...[
                          const SizedBox(height: 12),
                          FormError(store.error),
                          if (!store.useGuidedFallback)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                key: const Key(
                                  'assistant-fallback-after-error',
                                ),
                                onPressed: () => store.setGuidedFallback(true),
                                child: const Text(
                                  'Usar orientación básica local',
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                  _ComposerBar(
                    controller: _input,
                    enabled: !store.isSending,
                    onSend: () => _send(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _UnavailableView extends StatelessWidget {
  const _UnavailableView({
    required this.availability,
    required this.isChecking,
    required this.onRetry,
    required this.onEnableGuided,
  });

  final AssistantAvailability availability;
  final bool isChecking;
  final VoidCallback onRetry;
  final VoidCallback onEnableGuided;

  @override
  Widget build(BuildContext context) => PageContent(
    title: 'Asistente IA',
    children: [
      const _MedicalDisclaimerBanner(isAppleFoundation: false),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ExcludeSemantics(
              child: Icon(
                CupertinoIcons.wifi_slash,
                color: AppColors.purple,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    availability.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    availability.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            ExcludeSemantics(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.selection,
                  shape: BoxShape.circle,
                ),
                child: const Padding(
                  padding: EdgeInsets.all(18),
                  child: Icon(
                    CupertinoIcons.sparkles,
                    size: 36,
                    color: AppColors.purple,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Tu historial sigue disponible',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Los datos guardados en tu dispositivo se pueden consultar sin internet y sin activar el asistente.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.secondary),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      FilledButton(
        key: const Key('assistant-retry'),
        onPressed: isChecking ? null : onRetry,
        child: Text(isChecking ? 'Comprobando…' : 'Reintentar'),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        key: const Key('assistant-use-guided'),
        onPressed: isChecking ? null : onEnableGuided,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 48),
          side: const BorderSide(color: AppColors.purple),
          foregroundColor: AppColors.purple,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: const Text('Usar orientación básica local'),
      ),
    ],
  );
}

class _MedicalDisclaimerBanner extends StatelessWidget {
  const _MedicalDisclaimerBanner({required this.isAppleFoundation});
  final bool isAppleFoundation;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.selection,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExcludeSemantics(
          child: Icon(
            CupertinoIcons.heart_circle,
            color: AppColors.purple,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Orientación general · No sustituye al veterinario.',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                isAppleFoundation
                    ? 'Motor: Apple Foundation Models en el dispositivo.'
                    : 'Motor: Orientación básica local (sin diagnóstico clínico).',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ContextConsentCard extends StatelessWidget {
  const _ContextConsentCard({
    required this.summary,
    required this.hasAny,
    required this.onEdit,
  });

  final String summary;
  final bool hasAny;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      key: const Key('assistant-context-button'),
      onTap: onEdit,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: ExcludeSemantics(
                child: Icon(
                  hasAny
                      ? CupertinoIcons.checkmark_shield_fill
                      : CupertinoIcons.lock_shield,
                  color: AppColors.purple,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Solo compartiré los datos que autorices',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(summary, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Elegir',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.purple,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const ExcludeSemantics(
                        child: Icon(
                          CupertinoIcons.chevron_right,
                          size: 16,
                          color: AppColors.purple,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});
  final AssistantMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.sender == AssistantSender.user;
    if (isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          margin: const EdgeInsets.only(bottom: 12, left: 36),
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            color: AppColors.lavender,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.content,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if (message.sharedContextSummary.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Contexto: ${message.sharedContextSummary}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.ink),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final hasUrgentBanner = message.content.startsWith(
      VeterinarySafety.urgentVetBanner,
    );

    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        liveRegion: hasUrgentBanner,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          margin: const EdgeInsets.only(bottom: 12, right: 24),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomRight: Radius.circular(16),
              bottomLeft: Radius.circular(4),
            ),
            border: Border.all(
              color: hasUrgentBanner ? AppColors.error : AppColors.selection,
              width: hasUrgentBanner ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.selection,
                  child: const Icon(
                    CupertinoIcons.sparkles,
                    size: 16,
                    color: AppColors.purple,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message.content,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComposerBar extends StatelessWidget {
  const _ComposerBar({
    required this.controller,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.selection)),
    ),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            key: const Key('assistant-input'),
            controller: controller,
            enabled: enabled,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => onSend(),
            decoration: const InputDecoration(
              hintText: 'Escribe tu pregunta...',
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Semantics(
          button: true,
          label: 'Enviar pregunta',
          child: SizedBox(
            width: 48,
            height: 48,
            child: Material(
              color: AppColors.purple,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                key: const Key('assistant-send'),
                onTap: enabled ? onSend : null,
                borderRadius: BorderRadius.circular(14),
                child: const Icon(
                  CupertinoIcons.arrow_up,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
