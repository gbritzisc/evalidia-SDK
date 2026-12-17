## 0.0.4

* `DocumentData`/`NfcChipData`/`LivenessData` ahora pueden traer, ademas de
  lo que cura el backend, datos extraidos LOCALMENTE en el dispositivo
  (`portrait`/`selfie` y el resto de los campos de texto del documento:
  `personalNumber`, `birthDate`, `expiryDate`, `nationality`, `sex`) solo
  para que la app anfitriona los pueda mostrar de entrada (preview de
  fotos, tabla de datos mas completa) mientras el contrato real con el
  backend no los cura. Nunca se suben: son los mismos bytes/datos que
  `Results.toJson()` ya subio, devueltos ademas a la app via
  `DocumentData.withLocalData`/`NfcChipData.withLocalData`/
  `LivenessData.withLocalData` (ver Dart-doc de esas clases).

## 0.0.3

* Agrega `PartnerKeySessionTokenProvider`, la implementacion real (y
  normal para este producto) de `SessionTokenProvider`: cambia la
  `partnerKey` de un partner por un token efimero llamando
  `POST /partner/token` del backend de Evalidia. Antes de esto, el README
  describia un modelo con un backend de partner intermediario que nunca
  existio; ahora el SDK trae lo que de verdad hace falta.
* Corrige los Dart-doc de `EvalidiaConfig`/`SessionTokenProvider` que
  todavia describian ese modelo viejo.
* README: nueva seccion "Como cargar tus credenciales" (como guardar la
  `partnerKey` dentro de la app anfitriona, de mas a menos recomendado) y
  el ejemplo de Flutter actualizado para usar
  `PartnerKeySessionTokenProvider` en vez de un provider a mano.

## 0.0.2

* Reemplaza el `LICENSE`/`CHANGELOG` placeholder: deja explicito que el
  SDK es propietario (uso restringido a clientes autorizados por
  contrato), aunque el repositorio sea publico.

## 0.0.1

Primera version publicada.

* Capa fina sobre Regula Document Reader SDK y Face SDK: los 4 flows
  (`DocumentCaptureFlow`, `NfcChipFlow`, `FaceLivenessFlow`, `FaceMatchFlow`)
  hacen captura real con Regula y suben el resultado nativo casi crudo
  (`toJson()`) a un backend propio.
* `EvalidiaConfig.regulaLicenses` (`RegulaLicenses`): las licencias de
  Regula las carga la app anfitriona como asset propio (atadas a su
  package name), nunca viajan dentro de este SDK.
* `DeviceContext` / `EndUserContext` / `EvalidiaConfig.partnerId`: lo
  unico que esta capa agrega por su cuenta ademas de lo que ya resuelve
  Regula (dispositivo, usuario final, partner).
* `EvalidiaApiClient`: cliente HTTP hacia el backend de Evalidia
  (sesiones + captura por capacidad + cierre de sesion).
* Ningun flow decide "verificado" en el dispositivo: devuelven datos
  (score de liveness, resultado de passive authentication, score de
  match facial) y es el backend quien aplica el umbral.
