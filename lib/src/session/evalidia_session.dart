import '../evalidia_config.dart';

/// Una sesion de verificacion activa, devuelta por el backend al llamar
/// `EvalidiaSdk.startSession`.
///
/// TODO(contrato-backend): confirmar si [sessionToken] es el mismo token que
/// devolvio el [SessionTokenProvider] del partner, o si el backend emite un
/// segundo token de alcance mas acotado especifico para esta sesion (mas
/// seguro: ese segundo token solo sirve para los endpoints de esta sesion
/// puntual, no para crear sesiones nuevas).
class EvalidiaSession {
  const EvalidiaSession({
    required this.sessionId,
    required this.sessionToken,
    required this.expiresAt,
    required this.enabledCapabilities,
  });

  factory EvalidiaSession.fromJson(Map<String, Object?> json) => EvalidiaSession(
    sessionId: json['sessionId'] as String,
    sessionToken: json['sessionToken'] as String,
    expiresAt: DateTime.parse(json['expiresAt'] as String),
    enabledCapabilities: (json['enabledCapabilities'] as List<Object?>)
        .map((value) => _capabilityFromJson(value as String))
        .toSet(),
  );

  final String sessionId;
  final String sessionToken;
  final DateTime expiresAt;

  /// Que flujos puede ejecutar esta sesion, segun lo que el backend
  /// determino para este partner (no es una eleccion del cliente).
  final Set<EvalidiaCapability> enabledCapabilities;

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

EvalidiaCapability _capabilityFromJson(String value) => EvalidiaCapability.values.firstWhere(
  (c) => c.name == value,
  orElse: () => throw FormatException('Capacidad desconocida: $value'),
);
