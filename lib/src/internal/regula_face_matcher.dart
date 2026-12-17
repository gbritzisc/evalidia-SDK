import 'dart:typed_data';

import 'package:flutter_face_api/flutter_face_api.dart';

import 'capture_cache.dart';
import 'capture_exception.dart';

/// Capa muy fina sobre la comparacion facial 1:1 de Regula Face SDK: corre
/// LOCAL en el dispositivo (Regula no sube nada para esto) y devuelve el
/// `MatchFacesResponse` tal cual para que `FaceMatchFlow` suba su
/// `toJson()` casi crudo al backend, que es quien aplica el umbral y
/// decide `isMatch`.
class RegulaFaceMatcher {
  RegulaFaceMatcher({FaceSDK? sdk}) : _sdk = sdk ?? FaceSDK.instance;

  final FaceSDK _sdk;

  Future<MatchFacesResponse> match({
    required Uint8List reference,
    required FaceImageSource referenceSource,
    required Uint8List selfie,
  }) async {
    final request = MatchFacesRequest([
      MatchFacesImage(reference, _typeFor(referenceSource)),
      MatchFacesImage(selfie, ImageType.LIVE),
    ]);

    final response = await _sdk.matchFaces(request);

    final error = response.error;
    if (error != null) {
      throw CaptureException('Fallo la comparacion facial: ${error.message}', code: 'face_match_failed');
    }
    if (response.results.isEmpty) {
      throw const CaptureException('No se detecto un rostro en alguna de las imagenes.', code: 'face_not_found');
    }
    return response;
  }

  ImageType _typeFor(FaceImageSource source) => switch (source) {
    FaceImageSource.chip => ImageType.RFID,
    FaceImageSource.printedDocument => ImageType.PRINTED,
  };
}
