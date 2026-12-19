abstract final class VeterinarySafety {
  static const systemInstructions = '''
Eres el asistente de orientación general de Cat Companion para tutores de gatos.
Responde siempre en español claro, cercano y conciso (máximo 140 palabras).
Reglas obligatorias:
1. Ofrece únicamente orientación general de cuidado, prevención, higiene, alimentación y preparación de visitas veterinarias.
2. Nunca emitas diagnósticos médicos ni confirmes enfermedades.
3. Nunca recetes fármacos, suplementos ni calcules dosis de medicamentos humanos o veterinarios.
4. No sustituyes al médico veterinario. Ante síntomas persistentes, dolor o señales de alarma, recomienda acudir al veterinario de inmediato.
5. Usa únicamente la información que aparezca en el contexto autorizado incluido en el mensaje del usuario; si no se compartió contexto, no inventes datos del gato.
''';

  static const urgentVetBanner =
      'Aviso prioritario: lo que describes puede requerir atención veterinaria urgente. Contacta con tu clínica veterinaria o servicio de urgencias cuanto antes.';

  static const disclaimerFooter =
      'Orientación general · No sustituye la valoración de un veterinario.';

  static final List<RegExp> _redFlagPatterns = [
    RegExp(
      r'no\s+respira|dificultad\s+para\s+respirar|jadea|boca\s+abierta',
      caseSensitive: false,
    ),
    RegExp(
      r'convulsi[oó]n|temblor(es)?\s+fuertes|desmayo|colapso',
      caseSensitive: false,
    ),
    RegExp(
      r'veneno|envenen|t[oó]xic|lirio|paracetamol|ibuprofeno|lej[ií]a',
      caseSensitive: false,
    ),
    RegExp(
      r'no\s+orina|sin\s+orinar|sangre\s+en\s+(la\s+)?orina|sangrado|hemorragia',
      caseSensitive: false,
    ),
    RegExp(
      r'v[oó]mitos?\s+(continuos|repetidos|con\s+sangre)|diarrea\s+con\s+sangre',
      caseSensitive: false,
    ),
    RegExp(
      r'no\s+come\s+desde|lleva\s+\d+\s*(d[ií]as?|horas?)\s+sin\s+comer|letargo\s+extremo|no\s+se\s+mueve',
      caseSensitive: false,
    ),
  ];

  static final List<RegExp> _diagnosisOrDosageRequestPatterns = [
    RegExp(
      r'qu[eé]\s+(enfermedad|infecci[oó]n)\s+tiene|diagn[oó]stico',
      caseSensitive: false,
    ),
    RegExp(
      r'cu[aá]nt(o|a|os|as)\s+(mg|ml|gotas|pastillas)|qu[eé]\s+dosis|puedo\s+darle\s+(paracetamol|ibuprofeno|amoxicilina|antibi[oó]tico)',
      caseSensitive: false,
    ),
  ];

  static bool detectRedFlags(String text) =>
      _redFlagPatterns.any((pattern) => pattern.hasMatch(text));

  static bool requestsDiagnosisOrDosage(String text) =>
      _diagnosisOrDosageRequestPatterns.any(
        (pattern) => pattern.hasMatch(text),
      );

  static String composePrompt({
    required String question,
    required String authorizedContext,
  }) {
    final trimmedContext = authorizedContext.trim();
    if (trimmedContext.isEmpty) {
      return 'El tutor no compartió datos del perfil ni del historial.\nPregunta del tutor: ${question.trim()}';
    }
    return 'Contexto autorizado por el tutor:\n$trimmedContext\n\nPregunta del tutor: ${question.trim()}';
  }

  static String enforceSafety(
    String rawReply, {
    required bool hasRedFlags,
    required bool asksDiagnosisOrDosage,
  }) {
    final cleaned = rawReply.trim();
    final parts = <String>[
      if (hasRedFlags) urgentVetBanner,
      if (asksDiagnosisOrDosage) 'No puedo diagnosticar enfermedades ni indicar medicamentos o dosis concretas.',
      if (cleaned.isNotEmpty) cleaned,
      if (!cleaned.contains('No sustituye')) disclaimerFooter,
    ];
    return parts.join('\n\n');
  }

  static String buildGuidedLocalReply({
    required String question,
    required String authorizedContext,
  }) {
    final q = question.toLowerCase();
    final hasRedFlags = detectRedFlags(question);
    final asksDiagnosis = requestsDiagnosisOrDosage(question);
    final contextNote = authorizedContext.trim().isEmpty
        ? ''
        : 'Con los datos que autorizaste compartir:\n$authorizedContext\n\n';

    late final String body;
    if (hasRedFlags) {
      body = 'Mientras te pones en contacto con urgencias, mantén al gato en un espacio tranquilo, evita medicarlo por cuenta propia y ten a mano su historial de peso, vacunas y eventos.';
    } else if (asksDiagnosis) {
      body = 'Para decidir un tratamiento o dosis segura es imprescindible la exploración presencial de un médico veterinario. Puedes llevar anotados la fecha de inicio de los síntomas, su peso reciente y cualquier medicamento previo en la pestaña Historial.';
    } else if (q.contains('peso') ||
        q.contains('come') ||
        q.contains('aliment')) {
      body = 'Registrar el peso en condiciones similares (misma báscula y momento del día) ayuda a detectar cambios graduales. Anota también apetito, consumo de agua y nivel de actividad antes de tu próximo control veterinario.';
    } else if (q.contains('vacun') || q.contains('desparasit')) {
      body = 'La pauta de vacunación y desparasitación depende de la edad, estilo de vida (interior o con acceso al exterior) y criterio veterinario. Puedes guardar la fecha en Historial y programar el próximo refuerzo en Recordatorios.';
    } else if (q.contains('medic') ||
        q.contains('pastilla') ||
        q.contains('jarabe')) {
      body = 'Sigue exactamente la pauta indicada por tu veterinario sin ajustar dosis ni administrar fármacos de uso humano. En Historial puedes dejar constancia de cada toma y en Avisos programar las horas de administración.';
    } else {
      body = 'Para preparar mejor una consulta veterinaria, reúne los cambios recientes en comportamiento, alimentación, arenero y peso. Si notas apatía marcada, pérdida rápida de peso o cambios al respirar u orinar, solicita revisión profesional.';
    }

    return enforceSafety(
      '$contextNote$body',
      hasRedFlags: hasRedFlags,
      asksDiagnosisOrDosage: asksDiagnosis,
    );
  }
}
