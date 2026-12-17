import 'package:permission_handler/permission_handler.dart';

import 'capture_exception.dart';

/// Pide el permiso de camara antes de abrir la UI nativa de captura
/// (document scanner o liveness). Portado desde `CameraGuard` de exvalidia.
class CameraPermission {
  const CameraPermission();

  Future<void> ensure() async {
    final status = await Permission.camera.request();
    if (status.isGranted) return;

    if (status.isPermanentlyDenied || status.isRestricted) {
      throw const CaptureException(
        'El acceso a la camara esta bloqueado para esta app.',
        code: 'camera_permission_permanently_denied',
      );
    }
    throw const CaptureException(
      'Se necesita acceso a la camara para continuar.',
      code: 'camera_permission_denied',
    );
  }
}
