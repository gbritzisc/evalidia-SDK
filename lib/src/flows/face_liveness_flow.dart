import '../evalidia_config.dart';
import '../internal/camera_permission.dart';
import '../internal/capture_cache.dart';
import '../internal/capture_exception.dart';
import '../internal/regula_initializer.dart';
import '../internal/regula_liveness_checker.dart';
import '../models/capture_data.dart';
import '../models/verification_error.dart';
import '../models/verification_result.dart';
import 'verification_flow.dart';

/// Prueba de vida (liveness) via la camara frontal, con Regula Face SDK.
///
/// Sube el `LivenessResponse.toJson()` nativo casi tal cual (ver Dart-doc
/// de `DocumentCaptureFlow` sobre por que esta capa no cura esos datos).
class FaceLivenessFlow extends VerificationFlow<LivenessData> {
  const FaceLivenessFlow({required super.session, required super.apiClient});

  @override
  Future<VerificationResult<LivenessData>> start() async {
    final rejection = rejectIfCapabilityDisabled(EvalidiaCapability.faceLiveness);
    if (rejection != null) return rejection;

    try {
      await const CameraPermission().ensure();
      await const RegulaInitializer().ensureInitialized(apiClient.config);

      final checker = RegulaLivenessChecker(type: apiClient.config.livenessType);
      final response = await checker.check(tag: session.sessionId);

      // Bytes locales para la comparacion facial EN EL DISPOSITIVO (ver
      // FaceMatchFlow); no es lo que se sube, eso ya va adentro del toJson.
      CaptureCache.instance.putSelfie(session.sessionId, response.image);

      // Regula marca `toJson()` como `@visibleForTesting`, pero es la forma
      // documentada de serializar la respuesta para subirla a un backend.
      // ignore: invalid_use_of_visible_for_testing_member
      final data = await apiClient.submitFaceLiveness(session: session, payload: response.toJson());
      return VerificationSuccess(data.withLocalData(selfie: response.image));
    } on CaptureException catch (e) {
      return e.cancelled
          ? const VerificationCancelled()
          : VerificationFailure(VerificationError(code: e.code, message: e.message, cause: e));
    } catch (e) {
      return VerificationFailure(
        VerificationError(code: 'unexpected_error', message: 'Error inesperado en la prueba de vida.', cause: e),
      );
    }
  }
}
