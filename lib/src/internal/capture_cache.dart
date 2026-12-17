import 'dart:typed_data';

/// De donde salio la imagen de referencia con la que se compara la selfie.
enum FaceImageSource { chip, printedDocument }

class _SessionCapture {
  Uint8List? chipPortrait;
  Uint8List? documentPortrait;
  Uint8List? selfie;
}

/// Guarda, por `sessionId`, los bytes crudos que un flow necesita del
/// resultado de OTRO flow dentro de la misma sesion (ej. `FaceMatchFlow`
/// necesita la foto de referencia que dejo `DocumentCaptureFlow`/
/// `NfcChipFlow` y la selfie que dejo `FaceLivenessFlow`).
///
/// A proposito nunca sale de este archivo: los modelos publicos
/// (`DocumentData`, etc.) no retienen bytes crudos de imagen una vez
/// subidos (ver README, "minimizacion de datos"), asi que esta cache es
/// pura plomeria interna del SDK para que un flow pueda alimentar al
/// siguiente sin que el partner tenga que pasarse bytes de imagen a mano.
class CaptureCache {
  CaptureCache._();

  static final CaptureCache instance = CaptureCache._();

  final Map<String, _SessionCapture> _bySession = {};

  _SessionCapture _entry(String sessionId) =>
      _bySession.putIfAbsent(sessionId, _SessionCapture.new);

  void putChipPortrait(String sessionId, Uint8List? bytes) {
    if (bytes != null) _entry(sessionId).chipPortrait = bytes;
  }

  void putDocumentPortrait(String sessionId, Uint8List? bytes) {
    if (bytes != null) _entry(sessionId).documentPortrait = bytes;
  }

  void putSelfie(String sessionId, Uint8List? bytes) {
    if (bytes != null) _entry(sessionId).selfie = bytes;
  }

  /// El chip es mas confiable que la foto impresa: tiene prioridad.
  ({Uint8List bytes, FaceImageSource source})? referenceFor(String sessionId) {
    final entry = _bySession[sessionId];
    if (entry == null) return null;
    final chip = entry.chipPortrait;
    if (chip != null) return (bytes: chip, source: FaceImageSource.chip);
    final document = entry.documentPortrait;
    if (document != null) {
      return (bytes: document, source: FaceImageSource.printedDocument);
    }
    return null;
  }

  Uint8List? selfieFor(String sessionId) => _bySession[sessionId]?.selfie;

  void clear(String sessionId) => _bySession.remove(sessionId);
}
