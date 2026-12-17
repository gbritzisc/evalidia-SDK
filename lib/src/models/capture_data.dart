/// Datos extraidos de la captura de un documento de identidad.
///
/// El SDK NO arma esto: lo sube a nuestro backend casi crudo (el `toJson()`
/// nativo de Regula, ver `DocumentCaptureFlow`) y es el backend el que lo
/// interpreta y devuelve esta version curada. La capa del SDK se limita a
/// agregar contexto de dispositivo/usuario/partner, no a decidir la forma
/// de los datos de identidad (ver README, "capa sobre Regula").
///
/// TODO(contrato-backend): acordar el set completo de campos con un backend
/// real de Evalidia; estos son los minimos para que `exvalidia` siga
/// pudiendo mostrar algo util.
class DocumentData {
  const DocumentData({this.documentNumber, this.fullName, this.portraitImageId});

  factory DocumentData.fromJson(Map<String, Object?> json) => DocumentData(
    documentNumber: json['documentNumber'] as String?,
    fullName: json['fullName'] as String?,
    portraitImageId: json['portraitImageId'] as String?,
  );

  final String? documentNumber;
  final String? fullName;

  /// Id opaco de la foto del documento, guardada por el backend. Igual que
  /// [LivenessData.referenceImageId], el SDK no retiene ni reenvia los
  /// bytes crudos de la imagen: solo esta referencia.
  final String? portraitImageId;

  Map<String, Object?> toJson() => {
    if (documentNumber != null) 'documentNumber': documentNumber,
    if (fullName != null) 'fullName': fullName,
    if (portraitImageId != null) 'portraitImageId': portraitImageId,
  };
}

/// Resultado de la lectura del chip NFC del documento.
///
/// TODO(contrato-backend): el chip NO deberia validarse solo en el
/// dispositivo. Esta clase representa el resultado YA re-validado por el
/// backend (passive/active authentication contra los certificados de
/// Regula), no una afirmacion que hace el cliente por su cuenta. Ver
/// README, seccion "Re-verificacion server-side".
class NfcChipData {
  const NfcChipData({required this.passiveAuthenticationPassed, this.portraitImageId});

  factory NfcChipData.fromJson(Map<String, Object?> json) => NfcChipData(
    passiveAuthenticationPassed: json['passiveAuthenticationPassed'] as bool? ?? false,
    portraitImageId: json['portraitImageId'] as String?,
  );

  final bool passiveAuthenticationPassed;
  final String? portraitImageId;

  Map<String, Object?> toJson() => {
    'passiveAuthenticationPassed': passiveAuthenticationPassed,
    if (portraitImageId != null) 'portraitImageId': portraitImageId,
  };
}

/// Resultado de la prueba de vida (liveness).
///
/// TODO(contrato-backend): [livenessScore] y el umbral de aprobacion deben
/// vivir del lado del backend (configurable por partner), no hardcodeados
/// en el SDK ni decididos por el cliente.
class LivenessData {
  const LivenessData({required this.livenessScore, required this.referenceImageId});

  factory LivenessData.fromJson(Map<String, Object?> json) => LivenessData(
    livenessScore: (json['livenessScore'] as num?)?.toDouble() ?? 0,
    referenceImageId: json['referenceImageId'] as String? ?? '',
  );

  final double livenessScore;

  /// Id opaco de la imagen de referencia guardada en el backend. El SDK no
  /// retiene los bytes crudos de la captura una vez subidos.
  final String referenceImageId;

  Map<String, Object?> toJson() => {
    'livenessScore': livenessScore,
    'referenceImageId': referenceImageId,
  };
}

/// Resultado de comparar la selfie de prueba de vida contra la foto del
/// documento.
class FaceMatchData {
  const FaceMatchData({required this.matchScore, required this.isMatch});

  factory FaceMatchData.fromJson(Map<String, Object?> json) => FaceMatchData(
    matchScore: (json['matchScore'] as num?)?.toDouble() ?? 0,
    isMatch: json['isMatch'] as bool? ?? false,
  );

  final double matchScore;

  /// Decision final tomada por el backend aplicando su propio umbral
  /// (configurable por partner), no por el SDK.
  final bool isMatch;

  Map<String, Object?> toJson() => {'matchScore': matchScore, 'isMatch': isMatch};
}
