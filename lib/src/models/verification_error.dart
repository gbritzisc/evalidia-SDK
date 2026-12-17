/// Error estructurado de un flujo de verificacion.
///
/// TODO(contrato-backend): acordar una tabla cerrada de [code] entre
/// backend y SDK (ej. "session_expired", "document_unreadable",
/// "liveness_timeout", "nfc_chip_auth_failed", "network_error") para que el
/// partner pueda mostrar mensajes propios sin parsear [message] en texto
/// libre. "capability_not_enabled" (ver
/// `VerificationFlow.rejectIfCapabilityDisabled`) ya es local al SDK, sin
/// red de por medio, y no deberia necesitar acuerdo con el backend.
class VerificationError {
  const VerificationError({required this.code, required this.message, this.cause});

  final String code;
  final String message;
  final Object? cause;

  @override
  String toString() => 'VerificationError($code: $message)';
}
