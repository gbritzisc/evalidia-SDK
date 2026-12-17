import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_face_api/flutter_face_api.dart';

import '../evalidia_config.dart';
import 'capture_exception.dart';

/// Capa muy fina sobre Regula Face SDK para la prueba de vida: corre la UI
/// nativa y devuelve el `LivenessResponse` tal cual (sin curar nada de
/// negocio) para que `FaceLivenessFlow` suba su `toJson()` casi crudo al
/// backend.
///
/// La unica logica que SI vive aca es tecnica, no de negocio: si la prueba
/// fallo o el usuario cancelo, no hay nada util que subir, asi que se
/// traduce el motivo a un mensaje local (`reasonFor`) en vez de llegar a
/// subir un resultado vacio.
class RegulaLivenessChecker {
  RegulaLivenessChecker({FaceSDK? sdk, required EvalidiaLivenessType type})
    : _sdk = sdk ?? FaceSDK.instance,
      _type = _typeFor(type);

  final FaceSDK _sdk;
  final LivenessType _type;

  static LivenessType _typeFor(EvalidiaLivenessType type) => switch (type) {
    EvalidiaLivenessType.active => LivenessType.ACTIVE,
    EvalidiaLivenessType.passive => LivenessType.PASSIVE,
    EvalidiaLivenessType.passiveWithBlink => LivenessType.PASSIVE_WITH_BLINK,
  };

  Future<LivenessResponse> check({String? tag}) async {
    final response = await _sdk.startLiveness(
      config: LivenessConfig(
        livenessType: _type,
        // El cambio de camara solo tiene sentido sin gestos activos.
        cameraSwitchEnabled: _type != LivenessType.ACTIVE,
        tag: tag,
        skipStep: [LivenessSkipStep.ONBOARDING_STEP],
      ),
    );

    final error = response.error;
    if (error == null) return response;

    if (error.code == LivenessErrorCode.CANCELLED) {
      throw const CaptureException('Operacion cancelada.', code: 'cancelled', cancelled: true);
    }
    throw CaptureException(reasonFor(error), code: 'liveness_failed');
  }

  /// El SDK devuelve los mensajes en ingles: se traducen los casos comunes.
  @visibleForTesting
  static String reasonFor(LivenessException error) => switch (error.code) {
    LivenessErrorCode.API_CALL_FAILED =>
      'No se pudo conectar con el servicio de prueba de vida. '
          'Revisá la conexión a Internet y volvé a intentar.',
    LivenessErrorCode.PROCESSING_TIMEOUT => 'Se acabo el tiempo. Volve a intentar siguiendo las indicaciones.',
    LivenessErrorCode.APPLICATION_INACTIVE => 'La prueba se interrumpio porque la app paso a segundo plano.',
    LivenessErrorCode.BAD_FACE_QUALITY => 'No se vio bien el rostro. Proba con mas luz y sin anteojos ni gorra.',
    LivenessErrorCode.CAMERA_NOT_AVAILABLE => 'No hay una camara disponible en este telefono.',
    LivenessErrorCode.CAMERA_NO_PERMISSION => 'La app no tiene permiso para usar la camara.',
    LivenessErrorCode.NO_LICENSE => 'El servicio de prueba de vida no tiene una licencia valida.',
    _ => 'No se pudo completar la prueba de vida (${error.code.name}). Volve a intentar.',
  };
}
