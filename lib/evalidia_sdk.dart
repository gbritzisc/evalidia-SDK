/// Evalidia SDK - punto de entrada publico.
///
/// Esta es la UNICA puerta de entrada para quien integra el SDK en su app
/// (p. ej. la app de Claro). Todo lo que vive en `lib/src/` es
/// implementacion interna y no deberia importarse directamente desde fuera
/// de este paquete.
///
/// ESTADO: borrador de contrato, sin implementacion funcional todavia.
/// Ver README.md para el contexto completo y las decisiones abiertas que
/// quedan pendientes de acordar con el desarrollador del backend.
library;

export 'src/evalidia_config.dart';
export 'src/evalidia_sdk_client.dart';
export 'src/session/session_token_provider.dart';
export 'src/session/partner_key_session_token_provider.dart';
export 'src/session/evalidia_session.dart';
export 'src/flows/verification_flow.dart';
export 'src/flows/document_capture_flow.dart';
export 'src/flows/nfc_chip_flow.dart';
export 'src/flows/face_liveness_flow.dart';
export 'src/flows/face_match_flow.dart';
export 'src/models/capture_data.dart';
export 'src/models/verification_result.dart';
export 'src/models/verification_error.dart';
export 'src/models/device_context.dart';
export 'src/models/end_user_context.dart';
export 'src/models/verification_submission.dart';
export 'src/network/evalidia_api_client.dart';
