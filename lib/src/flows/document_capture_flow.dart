import '../evalidia_config.dart';
import '../internal/camera_permission.dart';
import '../internal/capture_cache.dart';
import '../internal/capture_exception.dart';
import '../internal/regula_document_gateway.dart';
import '../internal/regula_initializer.dart';
import '../models/capture_data.dart';
import '../models/verification_error.dart';
import '../models/verification_result.dart';
import 'verification_flow.dart';

/// Captura un documento de identidad (frente/dorso + MRZ) con Regula
/// Document Reader.
///
/// Esta capa no decide nada sobre el contenido capturado: sube el
/// `Results.toJson()` nativo de Regula casi tal cual (ver
/// `EvalidiaApiClient.submitDocumentCapture`) y es nuestro backend el que
/// lo interpreta. Lo unico que esta capa agrega es el contexto de sesion
/// (partner/usuario, ya resuelto al crear la sesion) — ver README,
/// "capa sobre Regula".
class DocumentCaptureFlow extends VerificationFlow<DocumentData> {
  const DocumentCaptureFlow({required super.session, required super.apiClient});

  @override
  Future<VerificationResult<DocumentData>> start() async {
    final rejection = rejectIfCapabilityDisabled(EvalidiaCapability.documentCapture);
    if (rejection != null) return rejection;

    try {
      await const CameraPermission().ensure();
      await const RegulaInitializer().ensureInitialized(apiClient.config);

      final gateway = RegulaDocumentGateway(scenario: apiClient.config.documentScenario);
      final results = await gateway.scan();

      // Bytes locales para la comparacion facial EN EL DISPOSITIVO (ver
      // FaceMatchFlow); no es lo que se sube, eso ya va adentro de
      // results.toJson().
      final portrait = await gateway.portraitOf(results);
      CaptureCache.instance.putDocumentPortrait(session.sessionId, portrait);
      final fields = await gateway.fieldsOf(results);

      final data = await apiClient.submitDocumentCapture(session: session, payload: results.toJson());
      return VerificationSuccess(
        data.withLocalData(
          portrait: portrait,
          personalNumber: fields.personalNumber,
          birthDate: fields.birthDate,
          expiryDate: fields.expiryDate,
          nationality: fields.nationality,
          sex: fields.sex,
        ),
      );
    } on CaptureException catch (e) {
      return e.cancelled
          ? const VerificationCancelled()
          : VerificationFailure(VerificationError(code: e.code, message: e.message, cause: e));
    } catch (e) {
      return VerificationFailure(
        VerificationError(code: 'unexpected_error', message: 'Error inesperado al escanear el documento.', cause: e),
      );
    }
  }
}
