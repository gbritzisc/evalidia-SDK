/// Error interno de un paso de captura (Regula, camara, NFC).
///
/// Cada flow publico (`DocumentCaptureFlow`, etc.) atrapa esto y lo traduce
/// a `VerificationCancelled` (si [cancelled]) o `VerificationFailure` con un
/// `VerificationError` (si no), nunca lo deja escapar como excepcion.
class CaptureException implements Exception {
  const CaptureException(this.message, {this.code = 'capture_failed', this.cancelled = false});

  final String message;
  final String code;

  /// El usuario cerro/cancelo la UI nativa de captura (no es un fallo).
  final bool cancelled;

  @override
  String toString() => 'CaptureException($code: $message)';
}
