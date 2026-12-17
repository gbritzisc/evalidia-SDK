import 'capture_data.dart';
import 'device_context.dart';
import 'end_user_context.dart';

/// Paquete final que agrupa todo lo que se envia al backend de Evalidia al
/// cierre de una sesion de verificacion:
///
///  - los resultados que ya respondio Regula para cada flujo corrido
///    (documento, chip NFC, prueba de vida, match facial — cada uno
///    `null` si esa capacidad no estaba habilitada para esta sesion, ver
///    [EvalidiaSession.enabledCapabilities]);
///  - [deviceContext]: de que dispositivo/app vino la captura;
///  - [endUserContext]: quien dice la app anfitriona que es el usuario.
///
/// Es el backend quien, con todo este conjunto, toma la decision final de
/// "verificado" (ver README, seccion "Quien decide").
class VerificationSubmission {
  const VerificationSubmission({
    required this.sessionId,
    required this.deviceContext,
    required this.endUserContext,
    this.documentData,
    this.nfcChipData,
    this.livenessData,
    this.faceMatchData,
  });

  final String sessionId;
  final DeviceContext deviceContext;
  final EndUserContext endUserContext;
  final DocumentData? documentData;
  final NfcChipData? nfcChipData;
  final LivenessData? livenessData;
  final FaceMatchData? faceMatchData;

  Map<String, Object?> toJson() => {
    'sessionId': sessionId,
    'device': deviceContext.toJson(),
    'endUser': endUserContext.toJson(),
    if (documentData != null) 'document': documentData!.toJson(),
    if (nfcChipData != null) 'nfcChip': nfcChipData!.toJson(),
    if (livenessData != null) 'liveness': livenessData!.toJson(),
    if (faceMatchData != null) 'faceMatch': faceMatchData!.toJson(),
  };
}
