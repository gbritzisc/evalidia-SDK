import 'verification_error.dart';

/// Resultado de ejecutar un flujo de verificacion (captura de documento,
/// lectura NFC, prueba de vida o match facial).
///
/// Deliberadamente NO es un simple bool. La decision final de "verificado /
/// no verificado" la toma el backend (ver README, seccion "quien decide");
/// el partner recibe el detalle estructurado para poder loguear/mostrar UI,
/// pero no deberia re-implementar la logica de aprobacion en el cliente.
sealed class VerificationResult<T> {
  const VerificationResult();
}

class VerificationSuccess<T> extends VerificationResult<T> {
  const VerificationSuccess(this.data);

  final T data;
}

class VerificationFailure<T> extends VerificationResult<T> {
  const VerificationFailure(this.error);

  final VerificationError error;
}

/// El usuario cerro/cancelo el flujo antes de completarlo (distinto de un
/// error: no hay nada que reintentar automaticamente).
class VerificationCancelled<T> extends VerificationResult<T> {
  const VerificationCancelled();
}
