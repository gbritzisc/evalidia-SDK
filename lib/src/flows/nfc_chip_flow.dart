import '../evalidia_config.dart';
import '../internal/capture_cache.dart';
import '../internal/capture_exception.dart';
import '../internal/regula_document_gateway.dart';
import '../internal/regula_initializer.dart';
import '../models/capture_data.dart';
import '../models/verification_error.dart';
import '../models/verification_result.dart';
import 'verification_flow.dart';

/// Lee el chip NFC del documento (passive/active authentication) con
/// Regula Document Reader.
///
/// Igual que `DocumentCaptureFlow`: sube el `Results.toJson()` nativo casi
/// tal cual, sin decidir nada sobre los controles de seguridad del chip
/// (eso lo interpreta el backend). Requiere que `DocumentCaptureFlow` haya
/// corrido antes en esta misma sesion: la lectura del chip reusa la sesion
/// nativa del lector (necesita los datos de la pasada optica para acceder
/// al chip via BAC/PACE).
///
/// Nota de alcance: a diferencia de exvalidia, este SDK no distingue "NFC
/// apagado" de "sin hardware NFC" (eso requeria un canal nativo propio por
/// plataforma); confia en que el SDK nativo de Regula reporte el problema
/// al intentar leer.
class NfcChipFlow extends VerificationFlow<NfcChipData> {
  const NfcChipFlow({required super.session, required super.apiClient});

  @override
  Future<VerificationResult<NfcChipData>> start() async {
    final rejection = rejectIfCapabilityDisabled(EvalidiaCapability.nfcChipRead);
    if (rejection != null) return rejection;

    try {
      await const RegulaInitializer().ensureInitialized(apiClient.config);

      final gateway = RegulaDocumentGateway(scenario: apiClient.config.documentScenario);
      if (!await gateway.isChipReadAvailable) {
        throw const CaptureException(
          'No se puede leer el chip NFC en este dispositivo (sin hardware, apagado, '
          'o la licencia actual no lo permite).',
          code: 'nfc_chip_unavailable',
        );
      }

      final results = await gateway.readChip();

      final portrait = await gateway.portraitOf(results, fromChip: true);
      CaptureCache.instance.putChipPortrait(session.sessionId, portrait);
      final fields = await gateway.fieldsOf(results, fromChip: true);

      final data = await apiClient.submitNfcChipRead(session: session, payload: results.toJson());
      return VerificationSuccess(
        data.withLocalData(
          portrait: portrait,
          fullName: fields.fullName,
          documentNumber: fields.documentNumber,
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
        VerificationError(code: 'unexpected_error', message: 'Error inesperado al leer el chip NFC.', cause: e),
      );
    }
  }
}
