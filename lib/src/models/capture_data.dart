import 'dart:typed_data';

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
  const DocumentData({
    this.documentNumber,
    this.fullName,
    this.portraitImageId,
    this.personalNumber,
    this.birthDate,
    this.expiryDate,
    this.nationality,
    this.sex,
    this.portrait,
  });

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

  /// Resto de los campos de texto del documento. A diferencia de
  /// [documentNumber]/[fullName] (que vienen curados por el backend), estos
  /// todavia no estan en el contrato (ver TODO de la clase): se extraen
  /// LOCALMENTE del resultado nativo de Regula, solo para mostrarlos en el
  /// dispositivo mientras el backend no los devuelve.
  final String? personalNumber;
  final String? birthDate;
  final String? expiryDate;
  final String? nationality;
  final String? sex;

  /// Bytes de la foto del documento, solo para una preview EN EL
  /// DISPOSITIVO. Nunca viene de ni se manda al backend (eso ya va adentro
  /// del `Results.toJson()` que sube `DocumentCaptureFlow`): a diferencia de
  /// [portraitImageId], esto no es una referencia retenida, son los mismos
  /// bytes que ya tenia el dispositivo antes de subir nada.
  final Uint8List? portrait;

  Map<String, Object?> toJson() => {
    if (documentNumber != null) 'documentNumber': documentNumber,
    if (fullName != null) 'fullName': fullName,
    if (portraitImageId != null) 'portraitImageId': portraitImageId,
  };

  /// Copia este resultado agregando lo que `DocumentCaptureFlow` extrajo
  /// localmente (ver Dart-doc de la clase): nunca pisa lo que ya vino
  /// curado del backend.
  DocumentData withLocalData({
    Uint8List? portrait,
    String? personalNumber,
    String? birthDate,
    String? expiryDate,
    String? nationality,
    String? sex,
  }) => DocumentData(
    documentNumber: documentNumber,
    fullName: fullName,
    portraitImageId: portraitImageId,
    portrait: portrait ?? this.portrait,
    personalNumber: personalNumber ?? this.personalNumber,
    birthDate: birthDate ?? this.birthDate,
    expiryDate: expiryDate ?? this.expiryDate,
    nationality: nationality ?? this.nationality,
    sex: sex ?? this.sex,
  );
}

/// Resultado de la lectura del chip NFC del documento.
///
/// TODO(contrato-backend): el chip NO deberia validarse solo en el
/// dispositivo. Esta clase representa el resultado YA re-validado por el
/// backend (passive/active authentication contra los certificados de
/// Regula), no una afirmacion que hace el cliente por su cuenta. Ver
/// README, seccion "Re-verificacion server-side".
class NfcChipData {
  const NfcChipData({
    required this.passiveAuthenticationPassed,
    this.portraitImageId,
    this.fullName,
    this.documentNumber,
    this.personalNumber,
    this.birthDate,
    this.expiryDate,
    this.nationality,
    this.sex,
    this.portrait,
  });

  factory NfcChipData.fromJson(Map<String, Object?> json) => NfcChipData(
    passiveAuthenticationPassed: json['passiveAuthenticationPassed'] as bool? ?? false,
    portraitImageId: json['portraitImageId'] as String?,
  );

  final bool passiveAuthenticationPassed;
  final String? portraitImageId;

  /// Datos de texto leidos del chip (mas confiables que la lectura optica).
  /// Igual que en [DocumentData], son locales: el contrato con el backend
  /// todavia no los cura (ver TODO de esa clase).
  final String? fullName;
  final String? documentNumber;
  final String? personalNumber;
  final String? birthDate;
  final String? expiryDate;
  final String? nationality;
  final String? sex;

  /// Foto guardada en el chip, solo para una preview EN EL DISPOSITIVO
  /// (ver Dart-doc de [DocumentData.portrait]).
  final Uint8List? portrait;

  Map<String, Object?> toJson() => {
    'passiveAuthenticationPassed': passiveAuthenticationPassed,
    if (portraitImageId != null) 'portraitImageId': portraitImageId,
  };

  /// Copia este resultado agregando lo que `NfcChipFlow` extrajo
  /// localmente del chip (ver Dart-doc de la clase).
  NfcChipData withLocalData({
    Uint8List? portrait,
    String? fullName,
    String? documentNumber,
    String? personalNumber,
    String? birthDate,
    String? expiryDate,
    String? nationality,
    String? sex,
  }) => NfcChipData(
    passiveAuthenticationPassed: passiveAuthenticationPassed,
    portraitImageId: portraitImageId,
    portrait: portrait ?? this.portrait,
    fullName: fullName ?? this.fullName,
    documentNumber: documentNumber ?? this.documentNumber,
    personalNumber: personalNumber ?? this.personalNumber,
    birthDate: birthDate ?? this.birthDate,
    expiryDate: expiryDate ?? this.expiryDate,
    nationality: nationality ?? this.nationality,
    sex: sex ?? this.sex,
  );
}

/// Resultado de la prueba de vida (liveness).
///
/// TODO(contrato-backend): [livenessScore] y el umbral de aprobacion deben
/// vivir del lado del backend (configurable por partner), no hardcodeados
/// en el SDK ni decididos por el cliente.
class LivenessData {
  const LivenessData({required this.livenessScore, required this.referenceImageId, this.selfie});

  factory LivenessData.fromJson(Map<String, Object?> json) => LivenessData(
    livenessScore: (json['livenessScore'] as num?)?.toDouble() ?? 0,
    referenceImageId: json['referenceImageId'] as String? ?? '',
  );

  final double livenessScore;

  /// Id opaco de la imagen de referencia guardada en el backend. El SDK no
  /// retiene los bytes crudos de la captura una vez subidos.
  final String referenceImageId;

  /// Foto de la selfie tomada durante la prueba de vida, solo para una
  /// preview EN EL DISPOSITIVO (ver Dart-doc de [DocumentData.portrait]).
  final Uint8List? selfie;

  Map<String, Object?> toJson() => {
    'livenessScore': livenessScore,
    'referenceImageId': referenceImageId,
  };

  /// Copia este resultado agregando la selfie que `FaceLivenessFlow` ya
  /// tenia localmente (ver Dart-doc de la clase).
  LivenessData withLocalData({Uint8List? selfie}) => LivenessData(
    livenessScore: livenessScore,
    referenceImageId: referenceImageId,
    selfie: selfie ?? this.selfie,
  );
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
