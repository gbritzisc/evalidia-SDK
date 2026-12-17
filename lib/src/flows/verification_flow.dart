import '../evalidia_config.dart';
import '../models/verification_error.dart';
import '../models/verification_result.dart';
import '../network/evalidia_api_client.dart';
import '../session/evalidia_session.dart';

/// Base comun de los flujos de verificacion (documento, NFC, prueba de
/// vida, match facial).
///
/// Cada subclase es independiente y modular a proposito: un partner puede
/// correr solo el flujo que necesite (ej. solo NFC, o solo liveness) o
/// cualquier mezcla, en el orden que le sirva (salvo [FaceMatchFlow], que
/// por naturaleza necesita que ya haya corrido la captura de documento y/o
/// liveness en esta misma sesion, porque compara contra esas referencias).
/// Nada en este SDK obliga a correr los cuatro.
///
/// Cada subclase es responsable de lanzar su UI de captura nativa (camara /
/// lectura NFC) y de subir el resultado al backend a traves de
/// [apiClient]. El SDK no decide aqui que hacer con el resultado mas alla
/// de devolverlo: la aprobacion/rechazo final de la verificacion la
/// determina el backend (ver README).
abstract class VerificationFlow<TData> {
  const VerificationFlow({required this.session, required this.apiClient});

  final EvalidiaSession session;
  final EvalidiaApiClient apiClient;

  /// Lanza la UI de captura y sube el resultado. Nunca lanza una excepcion
  /// por un fallo esperable del flujo (documento ilegible, usuario cancela,
  /// red caida): esos casos se representan como [VerificationFailure] o
  /// [VerificationCancelled].
  Future<VerificationResult<TData>> start();

  /// Cada subclase debe llamar esto primero en [start], con su propia
  /// [EvalidiaCapability]. Devuelve un [VerificationFailure] si el backend
  /// no habilito esa capacidad para esta sesion/partner (ver
  /// [EvalidiaSession.enabledCapabilities]), o `null` si puede seguir.
  ///
  /// Esto no es el SDK "decidiendo" que capacidades existen (eso sigue
  /// siendo el backend, ver README, seccion "Quien decide"): es solo
  /// respetar localmente, y rapido, lo que el backend ya decidio — en vez
  /// de dejar que un partner dispare una UI de captura completa para
  /// enterarse recien al subir el resultado de que esa capacidad no esta
  /// habilitada.
  VerificationResult<TData>? rejectIfCapabilityDisabled(EvalidiaCapability capability) {
    if (session.enabledCapabilities.contains(capability)) return null;
    return VerificationFailure<TData>(
      VerificationError(
        code: 'capability_not_enabled',
        message:
            'La sesion no tiene habilitada la capacidad $capability para '
            'este partner.',
      ),
    );
  }
}
