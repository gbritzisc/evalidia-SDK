# Evalidia SDK

> **Estado: prueba de punta a punta.** Los 4 flows ya hacen captura real
> con Regula (Document Reader + Face SDK, portado desde `exvalidia`) y
> suben el resultado a un backend real via HTTP. Ese backend es
> `evalidia_backend` (proyecto Laravel hermano): un MINI backend armado
> para poder probar este SDK de punta a punta mientras no hay un backend
> de produccion de Evalidia. El contrato de red (rutas, payloads) sigue
> siendo una propuesta a discutir con quien construya ese backend real;
> ver "Decisiones abiertas" mas abajo por lo que sigue sin cerrar.

## Que es esto

Evalidia no se va a vender como una app propia. Se vende como un **backend
de verificacion de identidad** (documento + chip NFC + prueba de vida +
match facial, usando los servicios de Regula) que clientes como Claro Chile
integran **dentro de su propia app**, para que su usuario final nunca tenga
que instalar una segunda app.

Este paquete es el SDK movil que hace de puente entre la app del cliente
(ej. la app de Claro) y el backend de Evalidia.

```
App de Claro (con este SDK adentro)  -->  backend de Evalidia  -->  Regula
```

El proyecto `exvalidia` (este mismo repositorio hermano) pasa a ser una app
de referencia/QA interna para probar el backend, no el producto final.

## evalidia_backend (mini backend de prueba)

Mientras no existe el backend de produccion de Evalidia, hay un tercer
proyecto hermano, `evalidia_backend` (Laravel + SQLite), que implementa el
contrato propuesto en `EvalidiaApiClient` (sesiones + los 4 endpoints de
captura + `/submit`) solo para poder probar este SDK de punta a punta:

```
exvalidia (con evalidia_sdk adentro)  -->  evalidia_backend  -->  (nada; mini backend de prueba)
```

No corre ninguna validacion de Regula server-side (eso es justo lo que
queda pendiente de un backend real, ver "Decisiones abiertas"): confia en
lo que ya capturo y subio el SDK, y aplica una politica simple
(`requireChip`/`matchThreshold` en su `config/evalidia.php`) para la
decision final de `/submit`. Correrlo: `php artisan serve --port=8099`
dentro de `evalidia_backend/`.

## Alcance de esta version

- **Si cubre, con una sola base de codigo**: apps nativas Android, apps
  nativas iOS (via [add-to-app](https://docs.flutter.dev/add-to-app) de
  Flutter) y apps Flutter.
- **No cubre todavia**: React Native (requeriria un wrapper nativo fino por
  plataforma alrededor de este mismo modulo) y Angular/Web (leer el chip
  NFC de un documento generalmente no es posible desde un navegador; un
  cliente web necesitaria un flujo distinto, probablemente sin NFC). Se
  deja como un caso aparte para cuando haya un cliente real que lo pida.

## Flujo de alto nivel propuesto

1. El **backend del partner** (ej. backend de Claro) se autentica
   server-to-server contra el backend de Evalidia con credenciales de
   partner de larga duracion (API key/secret, o mTLS). Esto nunca pasa por
   el telefono del usuario final.
2. El backend del partner le pide al backend de Evalidia un **token de
   sesion efimero** para ese usuario puntual.
3. La app del partner (con este SDK adentro) usa ese token para:
   - abrir una sesion (`EvalidiaSdk.startSession`),
   - correr los flujos habilitados para ese partner (documento, NFC,
     prueba de vida, match facial),
   - el SDK sube cada resultado al backend de Evalidia.
4. El backend de Evalidia es quien decide si la verificacion es valida
   (ver "Quien decide" mas abajo) y se lo informa al backend del partner
   (ej. via webhook o que el partner consulte el resultado).

Esto evita el problema de fondo de meter un SDK en la app de un tercero:
**no hay ningun secreto de partner de larga duracion dentro del binario de
la app**, solo un token que expira rapido y que el SDK obtuvo indirectamente
a traves del backend del propio partner.

## Quien decide "verificado"

A proposito, ningun flujo de este SDK devuelve un `bool` de
aprobado/rechazado calculado en el dispositivo. Devuelve datos (score de
liveness, si el chip paso passive authentication, score de match facial) y
es el **backend** quien aplica el umbral y toma la decision final. Un
dispositivo rooteado/modificado puede mentir sobre un resultado calculado
localmente; no puede mentir sobre una decision que toma el servidor.

## El SDK no cura los datos de identidad: los sube casi crudos

Decidido: este SDK es una **capa fina sobre el SDK de Regula**, no una
reimplementacion de su logica de verificacion. Cada flow llama a Regula,
sube el `toJson()` nativo del resultado (`Results`/`LivenessResponse`/
`MatchFacesResponse`) casi tal cual al backend, y es el backend quien lo
interpreta (usando los codigos estables que documenta Regula, como
`CheckResult`/`FieldType`, en vez de reglas propias de negocio). Lo unico
que esta capa agrega por su cuenta es contexto que Regula no tiene: datos
de dispositivo/app (`DeviceContext`), quien dice ser el usuario
(`EndUserContext`) y a que partner pertenece la sesion
(`EvalidiaConfig.partnerId`).

`DocumentData`/`NfcChipData`/`LivenessData`/`FaceMatchData` (lo que
devuelven los flows) ya NO son lo que el SDK calculo: son la version curada
minima que devuelve `evalidia_backend` como respuesta a cada subida, para
que la app anfitriona tenga algo tipado y simple con que mostrar progreso.

## Superficie publica (ver `lib/evalidia_sdk.dart`)

- `EvalidiaConfig` / `EvalidiaEnvironment` / `EvalidiaCapability`
- `SessionTokenProvider` (lo implementa el partner)
- `EvalidiaSdk` (`initialize`, `startSession`, y un metodo `xFlow(session)`
  por cada capacidad)
- `DocumentCaptureFlow`, `NfcChipFlow`, `FaceLivenessFlow`, `FaceMatchFlow`
- `VerificationResult<T>` (`VerificationSuccess` / `VerificationFailure` /
  `VerificationCancelled`), `VerificationError`
- `DocumentData`, `NfcChipData`, `LivenessData`, `FaceMatchData`
- `DeviceContext` — metadata de dispositivo/app anfitriona, recolectada
  automaticamente (`device_info_plus` + `package_info_plus`)
- `EndUserContext` — quien dice la app anfitriona que es el usuario
  (`userId`, `fullName?`, `nationalId?`)
- `VerificationSubmission` — junta todo lo anterior en un solo JSON
  (`EvalidiaSdk.submitVerification` lo arma y lo sube)
- `EvalidiaApiClient` — la capa de red, con los endpoints propuestos
  documentados en cada metodo (todos marcados `TODO(contrato-backend)`)

## Seguridad del canal SDK <-> backend (no negociable, independiente del contrato final)

- TLS 1.2+/1.3 con **certificate pinning** en el cliente movil.
- Ningun secreto de partner de larga duracion dentro de la app (ver flujo
  de arriba).
- Payloads de captura (imagenes, datos del chip) cifrados antes de salir
  del dispositivo, no solo protegidos por TLS.
- Anti-replay: nonce + timestamp por envio.
- Minimizacion de datos: el SDK no retiene bytes crudos de capturas una vez
  subidas (ver `referenceImageId` en `LivenessData` en vez de bytes).

## Decisiones abiertas para la reunion con el backend

- [ ] Formato exacto de cada endpoint en `EvalidiaApiClient` (hoy son
      propuestas, marcadas con `TODO(contrato-backend)` en el codigo).
- [ ] Vida util y alcance del token de sesion (¿el mismo token sirve para
      los 4 flujos o cada flujo pide uno nuevo?).
- [x] ¿El chip NFC se sube crudo o ya parseado por el SDK nativo de Regula
      en el dispositivo? Resuelto: crudo (`Results.toJson()` de la lectura
      RFID), igual que documento/liveness/match — ver seccion de arriba.
- [ ] Tabla cerrada de codigos de error (`VerificationError.code`).
- [ ] Notificacion de resultado al backend del partner: ¿webhook o polling?
- [x] Multi-tenencia: aislamiento de datos y credenciales por partner.
      Resuelto a nivel de contrato: `EvalidiaConfig.partnerId` identifica al
      partner en el SDK; `evalidia_backend` lo resuelve a una fila de su
      tabla `partners` (clave, capacidades habilitadas, umbral de match,
      si el chip es obligatorio) tanto al emitir el token de sesion como al
      decidir en `/submit` — nunca confia en un `partnerId` que mande el
      dispositivo (ver README de `evalidia_backend`). Pendiente para un
      backend de produccion: aislar tambien el *storage* por partner.
- [x] Licenciamiento de Regula: resuelto para esta version. Las licencias
      (atadas al package name de quien las pide) las carga la app
      anfitriona como asset PROPIO y se pasan como bytes a
      `EvalidiaConfig.regulaLicenses` (ver Dart-doc de `RegulaLicenses`):
      nunca viajan dentro de este SDK, porque cada partner necesita las
      suyas para su propio package name.
- [ ] Formato exacto de `POST /v1/sessions/{sessionId}/submit`
      (`EvalidiaApiClient.submitVerificationBundle`) y de su respuesta (hoy
      `Object` placeholder): ¿bool simple, score agregado, lista de motivos
      de rechazo?
- [ ] `EndUserContext.fullName`/`nationalId` son PII en claro a diferencia
      de `endUserReference` (ver Dart-doc de la clase): ¿van en el mismo
      body de `submit` o en un campo cifrado aparte? ¿el partner puede
      omitirlos si no quiere exponerlos al SDK?
