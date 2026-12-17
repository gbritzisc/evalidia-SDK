# Evalidia SDK

SDK de verificacion de identidad (documento, chip NFC, prueba de vida y
match facial, usando los servicios de Regula) para embeber en apps de
clientes de Evalidia.

## Alcance de esta version

- **Si cubre, con una sola base de codigo**: apps nativas Android, apps
  nativas iOS (via [add-to-app](https://docs.flutter.dev/add-to-app) de
  Flutter) y apps Flutter.
- **No cubre todavia**: React Native (requeriria un wrapper nativo fino por
  plataforma alrededor de este mismo modulo) y Angular/Web (leer el chip
  NFC de un documento generalmente no es posible desde un navegador; un
  cliente web necesitaria un flujo distinto, probablemente sin NFC). Se
  deja como un caso aparte para cuando haya un cliente real que lo pida.

## Como usarlo

### Flutter (apps 100% Flutter)

1. Agregalo al `pubspec.yaml` de tu app (fijate a un tag, nunca a una rama):

   ```yaml
   dependencies:
     evalidia_sdk:
       git:
         url: https://github.com/gbritzisc/evalidia-SDK.git
         ref: v0.0.2
   ```

2. Permisos nativos. **Android** (`android/app/src/main/AndroidManifest.xml`,
   `minSdk 24` o superior):

   ```xml
   <uses-permission android:name="android.permission.CAMERA" />
   <uses-permission android:name="android.permission.INTERNET" />
   <uses-permission android:name="android.permission.NFC" />
   <uses-feature android:name="android.hardware.camera" android:required="true" />
   <uses-feature android:name="android.hardware.nfc" android:required="false" />
   ```

   **iOS** (`ios/Runner/Info.plist`, mas la capability "Near Field
   Communication Tag Reading" en Xcode si tu partner necesita leer el chip):

   ```xml
   <key>NSCameraUsageDescription</key>
   <string>Necesitamos la camara para verificar tu identidad.</string>
   <key>NFCReaderUsageDescription</key>
   <string>Necesitamos leer el chip NFC de tu documento.</string>
   ```

3. Conseguí de Regula las licencias para EL package name/bundle id de TU
   app y empaquetalas como asset propio — el SDK no trae ninguna (ver
   `RegulaLicenses`).

4. Implementá `SessionTokenProvider` contra TU PROPIO backend (nunca
   hardcodees una API key de partner en la app) y arrancá el SDK:

   ```dart
   import 'package:evalidia_sdk/evalidia_sdk.dart' as evalidia;
   import 'package:flutter/services.dart' show rootBundle;

   class MyBackendTokenProvider implements evalidia.SessionTokenProvider {
     @override
     Future<String> fetchSessionToken({required String endUserReference}) async {
       // Llamada a TU backend (ya autenticado server-to-server contra
       // Evalidia), no directo al backend de Evalidia.
       final response = await myHttpClient.post('/evalidia/token', body: {
         'endUserReference': endUserReference,
       });
       return response.data['token'] as String;
     }
   }

   Future<void> bootstrapEvalidia() async {
     final docLicense = await rootBundle.load('assets/licenses/regula.license');
     final faceLicense = await rootBundle.load('assets/licenses/regula.face.license');

     final sdk = evalidia.EvalidiaSdk.initialize(evalidia.EvalidiaConfig(
       partnerId: 'tu-partner-id',
       environment: evalidia.EvalidiaEnvironment.production,
       baseUrl: Uri.parse('https://api.evalidia.com/'),
       sessionTokenProvider: MyBackendTokenProvider(),
       regulaLicenses: evalidia.RegulaLicenses(
         documentReader: docLicense,
         face: faceLicense,
       ),
     ));

     // Opcional pero recomendado: deja descargar la base de documentos de
     // Regula ANTES de abrir cualquier flow, para poder mostrar progreso.
     await sdk.prepareDeviceSdk(onProgress: (msg) => debugPrint(msg));
   }
   ```

5. Corré una sesion y los flujos habilitados para ese partner:

   ```dart
   final sdk = evalidia.EvalidiaSdk.instance;
   final session = await sdk.startSession(endUserReference: 'tu-user-id-123');

   final docResult = await sdk.documentCaptureFlow(session).start();
   switch (docResult) {
     case evalidia.VerificationSuccess(data: final data):
       debugPrint('Documento leido: ${data.documentNumber}');
     case evalidia.VerificationFailure(error: final error):
       debugPrint('Error: ${error.code} ${error.message}');
     case evalidia.VerificationCancelled():
       debugPrint('El usuario cancelo');
   }

   if (session.enabledCapabilities.contains(evalidia.EvalidiaCapability.nfcChipRead)) {
     await sdk.nfcChipFlow(session).start();
   }
   await sdk.faceLivenessFlow(session).start();
   await sdk.faceMatchFlow(session).start();

   // Cierra la sesion: junta lo que ya subio cada flow + contexto de
   // dispositivo/usuario y deja que el BACKEND decida "verificado".
   await sdk.submitVerification(
     session: session,
     endUserContext: evalidia.EndUserContext(userId: 'tu-user-id-123'),
   );
   ```

   `documentCaptureFlow`/`nfcChipFlow`/etc. abren la UI nativa de Regula
   (camara o NFC) y vuelven con un `VerificationResult<T>`.

### Android nativo (Kotlin/Java) o iOS nativo (Swift/Obj-C)

Esto NO es un SDK nativo (AAR/XCFramework): es un paquete **Flutter**. Para
usarlo desde una app 100% nativa, la via soportada es
[**add-to-app**](https://docs.flutter.dev/add-to-app) de Flutter: un modulo
Flutter chiquito (generado con `flutter create -t module`) que:

1. En su `pubspec.yaml` depende de `evalidia_sdk` igual que en la seccion
   de arriba.
2. Expone un entrypoint Dart minimo que arma `EvalidiaConfig` y corre los
   flows (lo mismo que el paso 4-5 de arriba), y devuelve el resultado a
   la app nativa por un `MethodChannel` (o `BasicMessageChannel`).
3. Desde Kotlin/Java (Android) o Swift/Obj-C (iOS), se embebe ese modulo
   como una `FlutterActivity`/`FlutterFragment` (Android) o
   `FlutterViewController` (iOS) solo para la pantalla de captura, y se
   vuelve a la UI nativa cuando el modulo manda el resultado por el
   channel.

Los permisos nativos (camara, NFC) y las licencias de Regula son los
mismos que en la seccion de Flutter — se declaran en el proyecto Android/
iOS anfitrion, no en el modulo Flutter.

**No cubierto todavia**: React Native y Angular/Web (ver "Alcance de esta
version" mas arriba).
