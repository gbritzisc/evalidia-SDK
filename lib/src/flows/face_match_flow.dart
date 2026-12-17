import '../evalidia_config.dart';
import '../internal/capture_cache.dart';
import '../internal/capture_exception.dart';
import '../internal/regula_face_matcher.dart';
import '../internal/regula_initializer.dart';
import '../models/capture_data.dart';
import '../models/verification_error.dart';
import '../models/verification_result.dart';
import 'verification_flow.dart';

/// Compara la selfie de la prueba de vida contra la foto extraida del
/// documento (chip si se leyo, si no la foto impresa).
///
/// Requiere que ya hayan corrido en esta misma sesion `FaceLivenessFlow`
/// (para la selfie) y `DocumentCaptureFlow` o `NfcChipFlow` (para la foto
/// de referencia) — ver `CaptureCache`.
class FaceMatchFlow extends VerificationFlow<FaceMatchData> {
  const FaceMatchFlow({required super.session, required super.apiClient});

  @override
  Future<VerificationResult<FaceMatchData>> start() async {
    final rejection = rejectIfCapabilityDisabled(EvalidiaCapability.faceMatch);
    if (rejection != null) return rejection;

    final reference = CaptureCache.instance.referenceFor(session.sessionId);
    final selfie = CaptureCache.instance.selfieFor(session.sessionId);
    if (reference == null || selfie == null) {
      return VerificationFailure(
        VerificationError(
          code: 'face_match_missing_inputs',
          message:
              'Falta correr DocumentCaptureFlow/NfcChipFlow (foto de referencia) '
              'y FaceLivenessFlow (selfie) antes de FaceMatchFlow.',
        ),
      );
    }

    try {
      await const RegulaInitializer().ensureInitialized(apiClient.config);

      final response = await RegulaFaceMatcher().match(
        reference: reference.bytes,
        referenceSource: reference.source,
        selfie: selfie,
      );

      // Regula marca `toJson()` como `@visibleForTesting`, pero es la forma
      // documentada de serializar la respuesta para subirla a un backend.
      // ignore: invalid_use_of_visible_for_testing_member
      final payload = response.toJson();
      payload['referenceSource'] = reference.source.name;

      final data = await apiClient.submitFaceMatch(session: session, payload: payload);

      return VerificationSuccess(data);
    } on CaptureException catch (e) {
      return e.cancelled
          ? const VerificationCancelled()
          : VerificationFailure(VerificationError(code: e.code, message: e.message, cause: e));
    } catch (e) {
      return VerificationFailure(
        VerificationError(code: 'unexpected_error', message: 'Error inesperado al comparar rostros.', cause: e),
      );
    }
  }
}
