// Ambos plugins definen clases con el mismo nombre (p. ej. InitConfig),
// por eso se importan con prefijo. Portado de RegulaSdkInitializer en
// exvalidia; la diferencia principal es que la licencia ya no se carga
// desde un asset del propio paquete: la trae `EvalidiaConfig.regulaLicenses`
// (ver Dart-doc de esa clase sobre por que las licencias no viven aca).
import 'package:flutter_document_reader_api/flutter_document_reader_api.dart' as dr;
import 'package:flutter_face_api/flutter_face_api.dart' as face;

import '../evalidia_config.dart';
import 'capture_exception.dart';

/// Idempotente: si ya esta listo, no vuelve a inicializar.
class RegulaInitializer {
  const RegulaInitializer();

  Future<void> ensureInitialized(
    EvalidiaConfig config, {
    void Function(String message)? onProgress,
  }) async {
    await _initDocumentReader(config, onProgress);
    onProgress?.call('Iniciando Face SDK...');
    await _initFaceSdk(config);
  }

  Future<void> _initDocumentReader(
    EvalidiaConfig config,
    void Function(String)? onProgress,
  ) async {
    final reader = dr.DocumentReader.instance;
    if (await reader.isReady) return;

    // La base de documentos (db.dat) no viene en el binario: se descarga la
    // primera vez y queda guardada en el telefono. Si ya esta, no baja nada.
    onProgress?.call('Preparando base de documentos...');
    final (dbOk, dbError) = await reader.prepareDatabase(
      config.documentDatabase,
      (p) => onProgress?.call(
        'Descargando base de documentos: ${p.progress}% '
        '(${_mb(p.downloadedBytes)} de ${_mb(p.totalBytes)} MB)',
      ),
    );
    if (!dbOk) {
      throw CaptureException(
        'No se pudo descargar la base de documentos de Regula '
        '(se necesita Internet la primera vez): '
        '${dbError?.message ?? 'error desconocido'}',
        code: 'document_database_download_failed',
      );
    }

    onProgress?.call('Iniciando Document Reader...');

    final license = config.regulaLicenses.documentReader;
    if (license == null) {
      throw const CaptureException(
        'Falta la licencia de Document Reader (EvalidiaConfig.regulaLicenses.documentReader).',
        code: 'missing_document_reader_license',
      );
    }

    final initConfig = dr.InitConfig(license)..delayedNNLoad = true;
    final (success, error) = await reader.initialize(initConfig);
    if (!success) {
      throw CaptureException(
        'No se pudo iniciar Document Reader: ${error?.message ?? 'error desconocido'}',
        code: 'document_reader_init_failed',
      );
    }
  }

  static String _mb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(0);

  Future<void> _initFaceSdk(EvalidiaConfig config) async {
    final sdk = face.FaceSDK.instance;
    if (!await sdk.isInitialized()) {
      final license = config.regulaLicenses.face;

      var (success, error) = await sdk.initialize(
        config: license == null ? null : face.InitConfig(license),
      );

      // Si la licencia local no habilita Face SDK, se reintenta sin ella:
      // el SDK trabaja en linea contra el servicio de Regula.
      if (!success && license != null && _isLicenseProblem(error)) {
        (success, error) = await sdk.initialize();
      }

      if (!success) {
        throw CaptureException(
          'No se pudo iniciar Face SDK: ${_describe(error)}',
          code: 'face_sdk_init_failed',
        );
      }
    }

    if (config.faceServiceUrl != null) {
      sdk.serviceUrl = config.faceServiceUrl.toString();
    }
  }

  static bool _isLicenseProblem(face.InitException? error) =>
      error == null ||
      error.code == face.InitErrorCode.BAD_LICENSE ||
      error.underlyingError != null;

  static String _describe(face.InitException? error) {
    if (error == null) return 'error desconocido';
    final parts = <String>[
      error.code.name,
      if (error.message.isNotEmpty) error.message,
    ];
    final license = error.underlyingError;
    if (license != null) {
      parts.add(
        'licencia: ${license.code.name}${license.message.isNotEmpty ? ' (${license.message})' : ''}',
      );
    }
    return parts.join(' - ');
  }
}
