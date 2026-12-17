import 'evalidia_config.dart';
import 'flows/document_capture_flow.dart';
import 'flows/face_liveness_flow.dart';
import 'flows/face_match_flow.dart';
import 'flows/nfc_chip_flow.dart';
import 'internal/capture_cache.dart';
import 'internal/regula_initializer.dart';
import 'models/capture_data.dart';
import 'models/device_context.dart';
import 'models/end_user_context.dart';
import 'models/verification_submission.dart';
import 'network/evalidia_api_client.dart';
import 'session/evalidia_session.dart';

/// Punto de entrada principal del SDK para quien lo integra.
///
/// Uso previsto:
/// ```dart
/// final sdk = EvalidiaSdk.initialize(myConfig);
/// final session = await sdk.startSession(endUserReference: 'claro-user-123');
/// final result = await sdk.documentCaptureFlow(session).start();
/// ```
class EvalidiaSdk {
  EvalidiaSdk._(this._config, this._apiClient);

  static EvalidiaSdk? _instance;

  final EvalidiaConfig _config;
  final EvalidiaApiClient _apiClient;

  /// Debe llamarse una sola vez, apenas arranca la app (o la pantalla que
  /// embebe el SDK si se usa add-to-app).
  static EvalidiaSdk initialize(EvalidiaConfig config, {EvalidiaApiClient? apiClient}) {
    final client = apiClient ?? EvalidiaApiClient(config: config);
    return _instance = EvalidiaSdk._(config, client);
  }

  static EvalidiaSdk get instance {
    final current = _instance;
    if (current == null) {
      throw StateError('EvalidiaSdk.initialize() debe llamarse antes de usar EvalidiaSdk.instance.');
    }
    return current;
  }

  /// Prepara el motor nativo de Regula en ESTE dispositivo: descarga la
  /// base de documentos la primera vez e inicia Document Reader / Face SDK
  /// con las licencias de [EvalidiaConfig.regulaLicenses]. Idempotente.
  ///
  /// Conviene llamarlo una sola vez al arrancar la app (o la pantalla que
  /// embebe el SDK), antes de correr cualquier flow, para poder mostrarle
  /// al usuario el progreso (ej. descarga de la base de documentos) en vez
  /// de que la demora aparezca recien dentro de `DocumentCaptureFlow`.
  /// Si no se llama, cada flow la corre igual por su cuenta sin progreso.
  Future<void> prepareDeviceSdk({void Function(String message)? onProgress}) {
    return const RegulaInitializer().ensureInitialized(_config, onProgress: onProgress);
  }

  /// Pide al backend una sesion de verificacion nueva para [endUserReference]
  /// (id propio del partner, no un dato personal en claro).
  ///
  /// Internamente usa `_config.sessionTokenProvider` para obtener el token
  /// efimero antes de llamar al backend (ver [SessionTokenProvider]).
  Future<EvalidiaSession> startSession({required String endUserReference}) async {
    final token = await _config.sessionTokenProvider.fetchSessionToken(
      endUserReference: endUserReference,
    );
    return _apiClient.createSession(sessionToken: token, endUserReference: endUserReference);
  }

  DocumentCaptureFlow documentCaptureFlow(EvalidiaSession session) =>
      DocumentCaptureFlow(session: session, apiClient: _apiClient);

  NfcChipFlow nfcChipFlow(EvalidiaSession session) =>
      NfcChipFlow(session: session, apiClient: _apiClient);

  FaceLivenessFlow faceLivenessFlow(EvalidiaSession session) =>
      FaceLivenessFlow(session: session, apiClient: _apiClient);

  FaceMatchFlow faceMatchFlow(EvalidiaSession session) =>
      FaceMatchFlow(session: session, apiClient: _apiClient);

  /// Junta en un solo JSON lo que ya respondio Regula en cada flujo
  /// corrido para esta sesion (pasar `null` en los que no corrieron, ej.
  /// si [EvalidiaSession.enabledCapabilities] no incluia esa capacidad)
  /// mas el contexto de dispositivo/app (recolectado automaticamente via
  /// [DeviceContext.collect]) y lo que la app anfitriona declara sobre el
  /// usuario ([endUserContext]), y lo sube al backend.
  ///
  /// Uso previsto, al final de los flujos de una sesion:
  /// ```dart
  /// await sdk.submitVerification(
  ///   session: session,
  ///   endUserContext: EndUserContext(
  ///     userId: 'claro-user-123',
  ///     fullName: 'Juana Perez',
  ///     nationalId: '12.345.678-9',
  ///   ),
  ///   documentData: documentResult,
  ///   nfcChipData: nfcResult,
  ///   livenessData: livenessResult,
  ///   faceMatchData: faceMatchResult,
  /// );
  /// ```
  Future<Object> submitVerification({
    required EvalidiaSession session,
    required EndUserContext endUserContext,
    DocumentData? documentData,
    NfcChipData? nfcChipData,
    LivenessData? livenessData,
    FaceMatchData? faceMatchData,
  }) async {
    final deviceContext = await DeviceContext.collect();
    final submission = VerificationSubmission(
      sessionId: session.sessionId,
      deviceContext: deviceContext,
      endUserContext: endUserContext,
      documentData: documentData,
      nfcChipData: nfcChipData,
      livenessData: livenessData,
      faceMatchData: faceMatchData,
    );
    try {
      return await _apiClient.submitVerificationBundle(session: session, submission: submission);
    } finally {
      // La sesion se cierra aca: lo que quedo cacheado para encadenar flows
      // (ver CaptureCache) ya no hace falta.
      CaptureCache.instance.clear(session.sessionId);
    }
  }
}
