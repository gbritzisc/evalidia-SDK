/// Provee el token de sesion de corta vida que este SDK necesita para
/// iniciar un flujo de verificacion.
///
/// Quien integra el SDK (ej. el equipo de Claro) debe implementar esta
/// interfaz haciendo una llamada HTTPS a SU PROPIO backend, que a su vez ya
/// esta autenticado server-to-server contra el backend de Evalidia (API key
/// de partner, mTLS, o lo que se acuerde). El SDK, dentro de la app movil,
/// nunca ve esa credencial de partner de larga duracion: solo recibe el
/// token efimero que devuelve esta funcion.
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
