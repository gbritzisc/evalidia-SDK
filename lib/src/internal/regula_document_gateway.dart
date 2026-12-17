import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_document_reader_api/flutter_document_reader_api.dart';

import 'capture_exception.dart';

/// Capa muy fina sobre Regula Document Reader: abre la UI nativa de
/// escaneo/lectura de chip y devuelve el `Results` nativo tal cual, sin
/// extraer ni decidir nada de negocio. `DocumentCaptureFlow`/`NfcChipFlow`
/// suben `Results.toJson()` (practicamente crudo) a nuestro backend, que es
/// quien lo interpreta (ver README del SDK, "capa sobre Regula": esta capa
/// solo agrega dispositivo/usuario/partner, no logica de Regula).
///
/// Las dos excepciones a "no decidir nada" son puramente tecnicas, no de
/// negocio: detectar que el usuario cancelo la UI, y detectar que el
/// escaneo "termino" sin reconocer nada (para poder reintentar antes de
/// gastar una subida al backend).
class RegulaDocumentGateway {
  RegulaDocumentGateway({required String scenario, DocumentReader? reader})
    : _reader = reader ?? DocumentReader.instance,
      _scenario = Scenario.getByValue(scenario) ?? Scenario.FULL_PROCESS;

  final DocumentReader _reader;
  final Scenario _scenario;

  static const _notRecognized =
      'No se reconocio ningun documento. Apunta a la '
      'cedula con buena luz y volve a intentar.';

  Future<Results> scan() async {
    await _ensureReady();
    final results = await _run(
      (onDone) => _reader.startScanner(ScannerConfig.withScenario(_scenario), onDone),
      errorMessage: 'No se pudo leer el documento. Volve a intentar.',
      timeoutMessage: _notRecognized,
    );

    final recognized = (results.documentType?.isNotEmpty ?? false) || (results.textResult?.fields.isNotEmpty ?? false);
    if (!recognized) {
      throw const CaptureException(_notRecognized, code: 'document_not_recognized');
    }
    return results;
  }

  Future<bool> get isChipReadAvailable => _reader.isRFIDAvailableForUse();

  Future<Results> readChip() => _ensureReady().then(
    (_) => _run(
      (onDone) => _reader.rfid(RFIDConfig(onDone)),
      errorMessage:
          'No se pudo leer el chip. Mantene el telefono quieto sobre la '
          'cedula y volve a intentar.',
      timeoutMessage:
          'Se acabo el tiempo para leer el chip. Apoya el telefono sobre '
          'la cedula y no lo muevas hasta que termine.',
    ),
  );

  /// Bytes de la foto del titular, para la comparacion facial LOCAL (ver
  /// `CaptureCache`): no tiene que ver con lo que se sube al backend, que
  /// ya lleva esta misma imagen adentro de `Results.toJson()`.
  Future<Uint8List?> portraitOf(Results results, {bool fromChip = false}) => fromChip
      ? results.graphicFieldImageByTypeSource(GraphicFieldType.PORTRAIT, ResultType.RFID_IMAGE_DATA)
      : results.graphicFieldImageByType(GraphicFieldType.PORTRAIT);

  /// Campos de texto leidos del documento (optico o chip), para mostrarlos
  /// EN EL DISPOSITIVO mientras el contrato con el backend no los cura
  /// (ver TODO en `DocumentData`/`NfcChipData`). Igual que [portraitOf],
  /// esto no afecta lo que se sube: `Results.toJson()` ya lleva estos
  /// mismos datos.
  Future<IdDocumentFields> fieldsOf(Results results, {bool fromChip = false}) async {
    Future<String?> text(FieldType type) => fromChip
        ? results.textFieldValueByTypeSource(type, ResultType.RFID_TEXT_DATA)
        : results.textFieldValueByType(type);

    var fullName = await text(FieldType.SURNAME_AND_GIVEN_NAMES);
    if (fullName == null) {
      final surname = await text(FieldType.SURNAME);
      final given = await text(FieldType.GIVEN_NAMES);
      final joined = [surname, given].whereType<String>().join(' ').trim();
      fullName = joined.isEmpty ? null : joined;
    }

    return IdDocumentFields(
      fullName: fullName,
      documentNumber: await text(FieldType.DOCUMENT_NUMBER),
      personalNumber: await text(FieldType.PERSONAL_NUMBER),
      birthDate: await text(FieldType.DATE_OF_BIRTH),
      expiryDate: await text(FieldType.DATE_OF_EXPIRY),
      nationality: await text(FieldType.NATIONALITY),
      sex: await text(FieldType.SEX),
    );
  }

  Future<void> _ensureReady() async {
    if (!await _reader.isReady) {
      throw const CaptureException(
        'El lector de documentos no esta inicializado.',
        code: 'document_reader_not_ready',
      );
    }
  }

  Future<Results> _run(
    void Function(DocumentReaderCompletion onDone) start, {
    required String errorMessage,
    required String timeoutMessage,
  }) async {
    final completer = Completer<Results>();
    start((action, results, error) {
      if (completer.isCompleted || !action.stopped()) return;

      if (action == DocReaderAction.CANCEL) {
        completer.completeError(
          const CaptureException('Operacion cancelada.', code: 'cancelled', cancelled: true),
        );
      } else if (action == DocReaderAction.ERROR || error != null) {
        completer.completeError(CaptureException(errorMessage, code: 'document_reader_error'));
      } else if (action == DocReaderAction.TIMEOUT || results == null) {
        completer.completeError(CaptureException(timeoutMessage, code: 'document_reader_timeout'));
      } else {
        completer.complete(results);
      }
    });
    return completer.future;
  }
}

/// Campos de texto de un documento, extraidos localmente (ver
/// [RegulaDocumentGateway.fieldsOf]).
class IdDocumentFields {
  const IdDocumentFields({
    this.fullName,
    this.documentNumber,
    this.personalNumber,
    this.birthDate,
    this.expiryDate,
    this.nationality,
    this.sex,
  });

  final String? fullName;
  final String? documentNumber;
  final String? personalNumber;
  final String? birthDate;
  final String? expiryDate;
  final String? nationality;
  final String? sex;
}
