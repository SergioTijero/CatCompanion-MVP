import 'package:cat_companion/core/models/assistant_models.dart';
import 'package:cat_companion/core/models/care_record.dart';
import 'package:cat_companion/core/models/cat_profile.dart';
import 'package:cat_companion/core/services/veterinary_safety.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });
  test('detects urgent red flags and enforces veterinary warning', () {
    expect(
      VeterinarySafety.detectRedFlags('Mi gato tiene dificultad para respirar'),
      isTrue,
    );
    expect(
      VeterinarySafety.detectRedFlags('¿Cuánto pesa un gato adulto normal?'),
      isFalse,
    );

    final enforced = VeterinarySafety.enforceSafety(
      'Observa su respiración.',
      hasRedFlags: true,
      asksDiagnosisOrDosage: false,
    );
    expect(enforced, startsWith(VeterinarySafety.urgentVetBanner));
    expect(enforced, contains(VeterinarySafety.disclaimerFooter));
  });

  test('refuses diagnosis or medication dosing requests', () {
    expect(
      VeterinarySafety.requestsDiagnosisOrDosage(
        '¿Qué dosis de amoxicilina le doy?',
      ),
      isTrue,
    );
    final reply = VeterinarySafety.buildGuidedLocalReply(
      question: '¿Qué dosis de paracetamol le puedo dar?',
      authorizedContext: '',
    );
    expect(reply, contains(VeterinarySafety.urgentVetBanner));
    expect(
      reply,
      contains('No puedo diagnosticar enfermedades ni indicar medicamentos'),
    );
  });

  test('SharedContextScope includes only authorized fields', () {
    const emptyScope = SharedContextScope();
    expect(emptyScope.hasAnyShared, isFalse);
    expect(
      emptyScope.buildAuthorizedContext(
        profile: const CatProfile(name: 'Napoleón', breed: 'Mestizo'),
      ),
      isEmpty,
    );

    const selectiveScope = SharedContextScope(
      shareProfile: true,
      shareWeight: true,
    );
    final built = selectiveScope.buildAuthorizedContext(
      profile: const CatProfile(name: 'Napoleón', breed: 'Mestizo'),
      latestWeight: CareRecord(
        id: 1,
        kind: CareKind.weight,
        title: 'Peso registrado',
        date: DateTime(2026, 11, 1),
        weightKg: 4.3,
      ),
      records: [
        CareRecord(
          id: 2,
          kind: CareKind.vaccine,
          title: 'Secreto no compartido',
          date: DateTime(2026, 11, 2),
        ),
      ],
    );
    expect(built, contains('Napoleón'));
    expect(built, contains('4,30 kg'));
    expect(built, isNot(contains('Secreto no compartido')));
  });
}
