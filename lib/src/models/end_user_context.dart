/// Datos del usuario tal como los declara la app anfitriona (ej. Claro ya
/// sabe quien es porque esta logueado), para que el backend pueda cruzarlos
/// contra lo que Regula lee del documento (ver [DocumentData.fullName] /
/// [DocumentData.documentNumber]) y detectar que alguien intenta verificar
/// la identidad de otra persona.
///
/// IMPORTANTE (ver README, seccion "minimizacion de datos"): a diferencia
/// de [EvalidiaSession]/`endUserReference`, que es deliberadamente un id
/// opaco sin PII, [fullName] y [nationalId] SI son datos personales en
/// claro. Son opcionales a proposito: un partner que no quiera exponerlos
/// al SDK puede omitirlos y dejar que el backend compare solo contra lo que
/// ya le llega aparte (ej. en su propio sistema), aceptando perder la
/// validacion cruzada en el momento de la captura.
///
/// TODO(contrato-backend): confirmar si [fullName]/[nationalId] deben ir
/// cifrados en un campo separado del resto del payload (no solo protegidos
/// por TLS), igual que las imagenes de captura.
class EndUserContext {
  const EndUserContext({required this.userId, this.fullName, this.nationalId});

  /// Id propio del partner para este usuario (el mismo `endUserReference`
  /// usado en `EvalidiaSdk.startSession`). Nunca un dato personal en claro.
  final String userId;

  /// Nombre completo tal como lo tiene la app anfitriona para este usuario.
  /// Opcional: ver nota de privacidad en la clase.
  final String? fullName;

  /// Identificador nacional del usuario tal como lo tiene la app anfitriona
  /// (ej. RUT en Chile). Opcional: ver nota de privacidad en la clase. Se
  /// llama `nationalId` y no `rut` para no acoplar el contrato publico a un
  /// solo pais si en el futuro hay partners fuera de Chile.
  final String? nationalId;

  Map<String, Object?> toJson() => {
    'userId': userId,
    if (fullName != null) 'fullName': fullName,
    if (nationalId != null) 'nationalId': nationalId,
  };
}
