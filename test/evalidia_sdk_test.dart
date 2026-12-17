import 'package:flutter_test/flutter_test.dart';

import 'package:evalidia_sdk/evalidia_sdk.dart';

class _FakeSessionTokenProvider implements SessionTokenProvider {
  @override
  Future<String> fetchSessionToken({required String endUserReference}) async {
    return 'fake-token-for-$endUserReference';
  }
}

void main() {
  tearDown(() {
    // No hay un metodo publico para resetear el singleton entre tests;
    // cada test de este archivo llama initialize() de nuevo, lo cual ya
    // reemplaza la instancia anterior.
  });

  test('EvalidiaSdk.instance lanza StateError si no se llamo initialize()', () {
    expect(() => EvalidiaSdk.instance, throwsStateError);
  });

  test('initialize() deja instance accesible', () {
    final config = EvalidiaConfig(
      partnerId: 'test-partner',
      environment: EvalidiaEnvironment.sandbox,
      baseUrl: Uri.parse('https://sandbox.example.invalid'),
      sessionTokenProvider: _FakeSessionTokenProvider(),
    );

    final sdk = EvalidiaSdk.initialize(config);

    expect(EvalidiaSdk.instance, same(sdk));
  });

  group('modularidad por capacidad', () {
    final config = EvalidiaConfig(
      partnerId: 'test-partner',
      environment: EvalidiaEnvironment.sandbox,
      baseUrl: Uri.parse('https://sandbox.example.invalid'),
      sessionTokenProvider: _FakeSessionTokenProvider(),
    );

    EvalidiaSession sessionWith(Set<EvalidiaCapability> capabilities) => EvalidiaSession(
      sessionId: 'session-1',
      sessionToken: 'token-1',
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      enabledCapabilities: capabilities,
    );

    test('un flujo no habilitado falla local, sin llegar a UnimplementedError', () async {
      final sdk = EvalidiaSdk.initialize(config);
      final session = sessionWith({EvalidiaCapability.faceLiveness});

      final result = await sdk.nfcChipFlow(session).start();

      expect(result, isA<VerificationFailure<NfcChipData>>());
      expect((result as VerificationFailure<NfcChipData>).error.code, 'capability_not_enabled');
    });

    test(
      'un flujo habilitado sigue de largo (ya no es UnimplementedError, pero '
      'en un test sin bindings de plugin la captura real falla igual)',
      () async {
        final sdk = EvalidiaSdk.initialize(config);
        final session = sessionWith({EvalidiaCapability.faceLiveness});

        // No hay PlatformChannel real en este entorno de test: la captura
        // con Regula/permission_handler falla, pero como VerificationFailure
        // (nunca como excepcion sin atrapar, ver DocString de VerificationFlow).
        final result = await sdk.faceLivenessFlow(session).start();
        expect(result, isA<VerificationFailure<LivenessData>>());
      },
    );
  });
}
