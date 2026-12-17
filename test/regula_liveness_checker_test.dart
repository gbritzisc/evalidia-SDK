import 'package:evalidia_sdk/src/internal/regula_liveness_checker.dart';
import 'package:flutter_face_api/flutter_face_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  LivenessException errorWith(LivenessErrorCode code) =>
      LivenessException.fromJson({'code': code.value, 'message': ''})!;

  test('traduce la falla de conexión', () {
    expect(
      RegulaLivenessChecker.reasonFor(errorWith(LivenessErrorCode.API_CALL_FAILED)),
      contains('conexión a Internet'),
    );
  });

  test('traduce mala calidad de rostro', () {
    expect(
      RegulaLivenessChecker.reasonFor(errorWith(LivenessErrorCode.BAD_FACE_QUALITY)),
      contains('rostro'),
    );
  });

  test('traduce falta de permiso de cámara', () {
    expect(
      RegulaLivenessChecker.reasonFor(errorWith(LivenessErrorCode.CAMERA_NO_PERMISSION)),
      contains('permiso'),
    );
  });

  test('traduce licencia inválida', () {
    expect(
      RegulaLivenessChecker.reasonFor(errorWith(LivenessErrorCode.NO_LICENSE)),
      contains('licencia'),
    );
  });

  test('cae a un mensaje genérico con el código incluido para casos no mapeados', () {
    final message =
        RegulaLivenessChecker.reasonFor(errorWith(LivenessErrorCode.ZOOM_NOT_SUPPORTED));
    expect(message, contains('ZOOM_NOT_SUPPORTED'));
  });
}
