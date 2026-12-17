import 'dart:convert';

import 'package:http/http.dart' as http;

import '../internal/capture_exception.dart';
import 'session_token_provider.dart';

/// Implementacion por defecto (y, para este producto, la normal) de
/// [SessionTokenProvider]: cambia la `partnerKey` de este partner —
/// cargada dentro de SU app, ver README "Como cargar tus credenciales" —
/// por un token de sesion efimero, llamando `POST /partner/token` del
/// UNICO backend de Evalidia con el header `X-Partner-Key` (ver Dart-doc
/// de `PartnerTokenController` en `evalidia_backend`).
///
/// Este producto no tiene un backend de partner intermediario: el partner
/// recibe su `partnerKey` de Evalidia y la carga en su propia app: es este
/// SDK, corriendo dentro de esa app, el que la usa para conseguir el token
/// de corta vida — nunca para ninguna otra llamada (captura, `/submit` ya
/// usan ese token efimero, nunca la key real). Ver mitigaciones (rate
/// limit, rotacion/revocacion) en el README de `evalidia_backend`.
class PartnerKeySessionTokenProvider implements SessionTokenProvider {
  PartnerKeySessionTokenProvider({
    required this.partnerKey,
    required this.baseUrl,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  /// API key de larga duracion de ESTE partner. Se carga en runtime desde
  /// un origen seguro (ver README) — nunca como string literal en el
  /// codigo fuente.
  final String partnerKey;

  /// Base URL del backend de Evalidia (la misma que [EvalidiaConfig.baseUrl]).
  final Uri baseUrl;

  final http.Client _http;

  @override
  Future<String> fetchSessionToken({required String endUserReference}) async {
    final base = baseUrl.path.endsWith('/') ? baseUrl : baseUrl.replace(path: '${baseUrl.path}/');
    final uri = base.resolve('partner/token');

    final http.Response response;
    try {
      response = await _http.post(
        uri,
        headers: {'Content-Type': 'application/json', 'X-Partner-Key': partnerKey},
        body: jsonEncode({'endUserReference': endUserReference}),
      );
    } on Object catch (e) {
      throw CaptureException('No se pudo conectar con el backend: $e', code: 'network_error');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CaptureException(
        'No se pudo obtener el token de sesion (${response.statusCode}): ${response.body}',
        code: 'partner_token_error_${response.statusCode}',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, Object?> || decoded['token'] is! String) {
      throw const CaptureException(
        'Respuesta invalida al pedir el token de sesion.',
        code: 'invalid_partner_token_response',
      );
    }
    return decoded['token'] as String;
  }
}
