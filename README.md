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

### Como cargar tus credenciales

Evalidia te entrega dos valores por partner: un `partnerId` (publico, no
secreto) y una `partnerKey` (API key de larga duracion, **secreta**). Este
producto no tiene un backend de partner intermediario: la `partnerKey` se
carga **dentro de tu propia app**, y es este SDK, corriendo ahi, el que la
usa para conseguir un token de sesion efimero (ver `PartnerKeySessionTokenProvider`
mas abajo) — para todo lo demas (capturas, `/submit`) el SDK usa ese token
efimero, nunca la `partnerKey` real.

Una key embebida en un APK/IPA siempre se puede extraer (decompilacion,
APK repackeado) — no hay forma de evitarlo del todo, por eso el backend de
Evalidia la limita a un solo uso por sesion y la puede revocar/rotar sin
que vos tengas que publicar una version nueva de tu app mientras tanto
(ver README de `evalidia_backend`, seccion `/api/partner/token`). Lo que
si depende de vos es como la guardas **dentro** de tu app. De mas a menos
recomendado:

1. **Storage nativo cifrado** (Android Keystore / iOS Keychain), por
   ejemplo con [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage),
   poblado la primera vez por tu propio mecanismo de distribucion (tu
   backend de releases, tu MDM, etc., no el de Evalidia). Permite rotar la
   key sin recompilar la app.
2. **Inyeccion en build-time**, via `--dart-define=PARTNER_KEY=...` leido
   con `String.fromEnvironment('PARTNER_KEY')`, con el valor real puesto
   por tu pipeline de CI/CD (variable secreta del pipeline) — **nunca
   comiteado al repo** ni puesto como default literal en el codigo. Es el
   piso minimo aceptable; no permite rotar sin recompilar.
3. **Nunca aceptable**: la key como string literal hardcodeado en un
   archivo `.dart` que se commitea, o logueada/mandada a un crash
   reporter/analytics.

Con la key cargada (por cualquiera de los medios de arriba), usa
`PartnerKeySessionTokenProvider` — ya incluido en el SDK, no hace falta
escribir tu propio `SessionTokenProvider`:

```dart
import 'package:evalidia_sdk/evalidia_sdk.dart' as evalidia;

final partnerKey = await miAlmacenSeguro.leer('evalidia_partner_key');
// o, minimo: const partnerKey = String.fromEnvironment('PARTNER_KEY');

final sdk = evalidia.EvalidiaSdk.initialize(evalidia.EvalidiaConfig(
  partnerId: 'tu-partner-id',
  environment: evalidia.EvalidiaEnvironment.production,
  baseUrl: Uri.parse('https://api.evalidia.com/'),
  sessionTokenProvider: evalidia.PartnerKeySessionTokenProvider(
    partnerKey: partnerKey,
    baseUrl: Uri.parse('https://api.evalidia.com/'),
  ),
  // ...regulaLicenses, etc. (ver paso a paso de Flutter mas abajo)
));
```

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

4. Cargá tu `partnerKey` de forma segura (ver "Como cargar tus
   credenciales" arriba) y arrancá el SDK con `PartnerKeySessionTokenProvider`:

   ```dart
   import 'package:evalidia_sdk/evalidia_sdk.dart' as evalidia;
   import 'package:flutter/services.dart' show rootBundle;

   Future<void> bootstrapEvalidia() async {
     final docLicense = await rootBundle.load('assets/licenses/regula.license');
     final faceLicense = await rootBundle.load('assets/licenses/regula.face.license');
     final partnerKey = await miAlmacenSeguro.leer('evalidia_partner_key');
     const baseUrl = 'https://api.evalidia.com/';

     final sdk = evalidia.EvalidiaSdk.initialize(evalidia.EvalidiaConfig(
       partnerId: 'tu-partner-id',
       environment: evalidia.EvalidiaEnvironment.production,
       baseUrl: Uri.parse(baseUrl),
       sessionTokenProvider: evalidia.PartnerKeySessionTokenProvider(
         partnerKey: partnerKey,
         baseUrl: Uri.parse(baseUrl),
       ),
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
