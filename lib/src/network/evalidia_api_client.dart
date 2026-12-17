import 'dart:convert';

import 'package:http/http.dart' as http;

import '../evalidia_config.dart';
import '../internal/capture_exception.dart';
import '../models/capture_data.dart';
import '../models/verification_submission.dart';
import '../session/evalidia_session.dart';

/// Punto UNICO de comunicacion con el backend de Evalidia.
///
/// Implementa el contrato propuesto en el Dart-doc de cada metodo contra
/// `evalidia_backend` (proyecto Laravel hermano, ver su README), el mini
/// backend armado para poder probar este SDK de punta a punta mientras no
/// hay un backend real de Evalidia. Los nombres de campo y las rutas son
/// los mismos que espera ese backend.
///
/// Supuestos de seguridad con los que se diseño esta clase (ver README del
/// SDK): toda llamada deberia ir sobre TLS con certificate pinning en
/// produccion (no implementado aqui, pendiente igual que la encriptacion
/// de payloads de captura) y [EvalidiaSession.sessionToken] es de corta
/// vida.
class EvalidiaApiClient {
  EvalidiaApiClient({required this.config, http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final EvalidiaConfig config;
  final http.Client _http;

  // Uri.resolve requiere que el path de baseUrl termine en "/" para
  // agregar en vez de reemplazar el ultimo segmento (ej. "api" por "v1").
  Uri _uri(String path) {
    final base = config.baseUrl;
    final normalized = base.path.endsWith('/') ? base : base.replace(path: '${base.path}/');
    return normalized.resolve(path);
  }

  Map<String, String> _headers(String bearerToken) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $bearerToken',
  };

  /// POST /v1/sessions
  Future<EvalidiaSession> createSession({
    required String sessionToken,
    required String endUserReference,
  }) async {
    final response = await _post(
      _uri('v1/sessions'),
      headers: _headers(sessionToken),
      body: {'partnerId': config.partnerId, 'endUserReference': endUserReference},
    );
    return EvalidiaSession.fromJson(response);
  }

  /// POST /v1/sessions/{sessionId}/document-capture
  Future<DocumentData> submitDocumentCapture({
    required EvalidiaSession session,
    required Object payload,
  }) async {
    final response = await _post(
      _uri('v1/sessions/${session.sessionId}/document-capture'),
      headers: _headers(session.sessionToken),
      body: payload as Map<String, Object?>,
    );
    return DocumentData.fromJson(response);
  }

  /// POST /v1/sessions/{sessionId}/nfc-chip
  Future<NfcChipData> submitNfcChipRead({
    required EvalidiaSession session,
    required Object payload,
  }) async {
    final response = await _post(
      _uri('v1/sessions/${session.sessionId}/nfc-chip'),
      headers: _headers(session.sessionToken),
      body: payload as Map<String, Object?>,
    );
    return NfcChipData.fromJson(response);
  }

  /// POST /v1/sessions/{sessionId}/face-liveness
  Future<LivenessData> submitFaceLiveness({
    required EvalidiaSession session,
    required Object payload,
  }) async {
    final response = await _post(
      _uri('v1/sessions/${session.sessionId}/face-liveness'),
      headers: _headers(session.sessionToken),
      body: payload as Map<String, Object?>,
    );
    return LivenessData.fromJson(response);
  }

  /// POST /v1/sessions/{sessionId}/face-match
  Future<FaceMatchData> submitFaceMatch({
    required EvalidiaSession session,
    required Object payload,
  }) async {
    final response = await _post(
      _uri('v1/sessions/${session.sessionId}/face-match'),
      headers: _headers(session.sessionToken),
      body: payload as Map<String, Object?>,
    );
    return FaceMatchData.fromJson(response);
  }

  /// POST /v1/sessions/{sessionId}/submit
  ///
  /// Cierra la sesion: junta en un solo JSON lo que ya respondio Regula
  /// para cada flujo corrido mas el contexto de dispositivo/app y el
  /// usuario declarado por la app anfitriona. El backend usa este conjunto
  /// para tomar la decision final (ver README, "Quien decide").
  ///
  /// TODO(contrato-backend): el tipo de retorno sigue siendo `Object`
  /// (hoy `{verified, checks, reasons}` segun `evalidia_backend`) porque el
  /// formato final de la decision es parte de lo pendiente de acordar con
  /// un backend real de Evalidia.
  Future<Object> submitVerificationBundle({
    required EvalidiaSession session,
    required VerificationSubmission submission,
  }) {
    return _post(
      _uri('v1/sessions/${session.sessionId}/submit'),
      headers: _headers(session.sessionToken),
      body: submission.toJson(),
    );
  }

  Future<Map<String, Object?>> _post(
    Uri uri, {
    required Map<String, String> headers,
    required Map<String, Object?> body,
  }) async {
    final http.Response response;
    try {
      response = await _http.post(uri, headers: headers, body: jsonEncode(body));
    } on Object catch (e) {
      throw CaptureException('No se pudo conectar con el backend: $e', code: 'network_error');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CaptureException(
        'El backend respondio ${response.statusCode}: ${response.body}',
        code: 'backend_error_${response.statusCode}',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, Object?>) {
      throw const CaptureException('Respuesta invalida del backend.', code: 'invalid_backend_response');
    }
    return decoded;
  }
}
