import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Metadata del dispositivo y de la app anfitriona (la app del partner
/// donde esta embebido este SDK), capturada automaticamente al construir
/// el envio final (ver [VerificationSubmission]).
///
/// No es un dato sensible del usuario: es contexto operativo para
/// fraude/soporte y para el licenciamiento de Regula por dispositivo (ver
/// item abierto en el README sobre licenciamiento).
class DeviceContext {
  const DeviceContext({
    required this.platform,
    required this.deviceModel,
    required this.osVersion,
    required this.appName,
    required this.appPackageName,
    required this.appVersion,
    required this.appBuildNumber,
    this.manufacturer,
  });

  /// `"android"` o `"ios"`.
  final String platform;

  /// Modelo del dispositivo (ej. "SM-G991B", "iPhone14,2").
  final String deviceModel;

  /// Fabricante del dispositivo. `null` en iOS (Apple no lo expone).
  final String? manufacturer;

  /// Version del sistema operativo (ej. "14", "17.4").
  final String osVersion;

  /// Nombre visible de la app anfitriona (ej. "Mi Claro").
  final String appName;

  /// Identificador de paquete/bundle de la app anfitriona
  /// (ej. "cl.claro.miclaro").
  final String appPackageName;

  /// Version publica de la app anfitriona (ej. "4.12.0").
  final String appVersion;

  /// Numero de build interno de la app anfitriona.
  final String appBuildNumber;

  /// Recolecta este contexto en runtime via `device_info_plus` y
  /// `package_info_plus`. Se llama automaticamente al armar el
  /// [VerificationSubmission]; no deberia necesitarse construirlo a mano.
  static Future<DeviceContext> collect() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final deviceInfoPlugin = DeviceInfoPlugin();

    final String platform;
    final String deviceModel;
    final String osVersion;
    final String? manufacturer;

    if (Platform.isIOS) {
      final iosInfo = await deviceInfoPlugin.iosInfo;
      platform = 'ios';
      deviceModel = iosInfo.utsname.machine;
      osVersion = iosInfo.systemVersion;
      manufacturer = null;
    } else {
      final androidInfo = await deviceInfoPlugin.androidInfo;
      platform = 'android';
      deviceModel = androidInfo.model;
      osVersion = androidInfo.version.release;
      manufacturer = androidInfo.manufacturer;
    }

    return DeviceContext(
      platform: platform,
      deviceModel: deviceModel,
      manufacturer: manufacturer,
      osVersion: osVersion,
      appName: packageInfo.appName,
      appPackageName: packageInfo.packageName,
      appVersion: packageInfo.version,
      appBuildNumber: packageInfo.buildNumber,
    );
  }

  Map<String, Object?> toJson() => {
    'platform': platform,
    'deviceModel': deviceModel,
    if (manufacturer != null) 'manufacturer': manufacturer,
    'osVersion': osVersion,
    'appName': appName,
    'appPackageName': appPackageName,
    'appVersion': appVersion,
    'appBuildNumber': appBuildNumber,
  };
}
