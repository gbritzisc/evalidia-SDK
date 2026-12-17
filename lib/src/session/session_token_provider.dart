/// Provee el token de sesion de corta vida que este SDK necesita para
/// iniciar un flujo de verificacion.
///
/// Para la mayoria de los partners alcanza con usar la implementacion que
/// ya trae el SDK, `PartnerKeySessionTokenProvider`: este producto no tiene
/// un backend de partner intermediario, asi que lo normal es cargar la
/// `partnerKey` propia (ver README, "Como cargar tus credenciales") y
/// dejar que esa clase pida el token efimero directo al backend de
/// Evalidia. Implementar esta interfaz a mano solo hace falta para un caso
/// avanzado (ej. cachear el token entre sesiones con una politica propia).
///
/// TODO(contrato-backend): acordar vida util del token (propuesta inicial:
/// minutos, acotado a una sola sesion de verificacion) y que pasa si expira
/// a mitad de un flujo (ej. a mitad de la lectura NFC).
abstract class SessionTokenProvider {
  /// Devuelve un token de sesion valido para iniciar una verificacion del
  /// usuario identificado por [endUserReference] (un id propio del partner,
  /// nunca un dato personal en claro como el numero de documento).
  Future<String> fetchSessionToken({required String endUserReference});
}
