import 'dart:typed_data';

import 'session/session_token_provider.dart';

/// Ambiente contra el que corre el SDK.
enum EvalidiaEnvironment { sandbox, production }

/// Capacidades de verificacion que un partner puede tener habilitadas.
///
/// Lo habilitado por sesion lo decide el backend segun el contrato comercial
/// del partner (ej. Claro puede no necesitar nfcChipRead si solo pide
/// prueba de vida). El SDK no decide esto localmente.
enum EvalidiaCapability { documentCapture, nfcChipRead, faceLiveness, faceMatch }

/// Tipo de prueba de vida que corre el SDK (ver Regula Face SDK).
///
/// [active] pide gestos (girar la cabeza, etc.), [passive] solo toma una
/// selfie y [passiveWithBlink] le suma el parpadeo. Se expone como enum
/// propio -y no el tipo nativo de Regula- para no atar la API publica del
/// SDK a una libreria concreta (ver nota similar en DocumentData).
enum EvalidiaLivenessType { active, passive, passiveWithBlink }

/// Licencias de Regula que activan el motor nativo en ESTE dispositivo.
///
/// IMPORTANTE: las licencias de Regula estan atadas al package
/// name/bundle id de la app que las usa. Como este SDK esta pensado para
/// vivir embebido en apps de terceros (ej. la app de Claro, con su propio
/// package name), estas licencias NO se empaquetan dentro del SDK: cada
/// app anfitriona carga sus propios archivos `.license` (los que le entrega
/// Regula para SU package name) como asset propio y pasa los bytes aca.
///
/// [documentReader] es obligatoria para `DocumentCaptureFlow`/`NfcChipFlow`.
/// [face] es opcional: sin ella, Face SDK intenta trabajar en linea contra
/// el servicio de Regula (ver RegulaSdkInitializer en el README de
/// exvalidia, mismo comportamiento que se porto aca).
class RegulaLicenses {
  const RegulaLicenses({this.documentReader, this.face});

  final ByteData? documentReader;
  final ByteData? face;
}

/// Configuracion de arranque del SDK.
///
/// IMPORTANTE: esta clase nunca recibe la `partnerKey` (API key de larga
/// duracion de este partner) directamente — solo conoce [partnerId]
/// (publico, no secreto) y un [SessionTokenProvider]. La `partnerKey` se le
/// pasa, en runtime y desde un origen seguro, a la implementacion por
/// defecto de ese provider (`PartnerKeySessionTokenProvider`) — ver README,
/// "Como cargar tus credenciales" — nunca como literal en el codigo fuente
/// ni como campo de este objeto de configuracion, para que no quede
/// serializable/logueable por accidente junto con el resto de [EvalidiaConfig].
class EvalidiaConfig {
  const EvalidiaConfig({
    required this.partnerId,
    required this.environment,
    required this.baseUrl,
    required this.sessionTokenProvider,
    this.regulaLicenses = const RegulaLicenses(),
    this.documentScenario = 'FullProcess',
    this.documentDatabase = 'Full',
    this.livenessType = EvalidiaLivenessType.active,
    this.faceServiceUrl,
  });

  /// Identificador publico del partner (ej. "claro-cl"). No es secreto.
  final String partnerId;

  final EvalidiaEnvironment environment;

  /// Base URL del backend de Evalidia para este [environment].
  /// TODO(contrato-backend): confirmar si sandbox/production son dominios
  /// distintos o el mismo dominio con un header/flag de ambiente.
  final Uri baseUrl;

  final SessionTokenProvider sessionTokenProvider;

  /// Licencias de Regula de ESTA app anfitriona (ver Dart-doc de
  /// [RegulaLicenses]). `null`/vacio corre el SDK sin licencia local de
  /// Document Reader, lo que en la practica significa que
  /// `DocumentCaptureFlow`/`NfcChipFlow` no van a poder iniciar el motor.
  final RegulaLicenses regulaLicenses;

  /// Escenario de Regula Document Reader (ej. "FullProcess", "FullAuth",
  /// "Mrz"). Mismo valor que `Scenario.getByValue` del SDK nativo de Regula.
  final String documentScenario;

  /// Base de documentos de Regula a descargar la primera vez
  /// ("Full" = todos los paises).
  final String documentDatabase;

  final EvalidiaLivenessType livenessType;

  /// URL del Face SDK Web Service. `null` = valor por defecto del SDK.
  final Uri? faceServiceUrl;
}
