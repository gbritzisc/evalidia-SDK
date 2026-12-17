import 'dart:convert';

import 'package:evalidia_sdk/evalidia_sdk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('PartnerKeySessionTokenProvider', () {
    test('manda la partnerKey en X-Partner-Key y devuelve el token', () async {
      http.Request? captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({'token': 'token-efimero-123', 'expiresAt': '2026-01-01T00:00:00Z'}),
          200,
        );
      });

      final provider = PartnerKeySessionTokenProvider(
        partnerKey: 'claro-cl-secret',
        baseUrl: Uri.parse('https://api.evalidia.com/'),
        httpClient: client,
      );

      final token = await provider.fetchSessionToken(endUserReference: 'user-123');

      expect(token, 'token-efimero-123');
      expect(captured!.url, Uri.parse('https://api.evalidia.com/partner/token'));
      expect(captured!.headers['X-Partner-Key'], 'claro-cl-secret');
      expect(jsonDecode(captured!.body), {'endUserReference': 'user-123'});
    });

    test('lanza si el backend rechaza la key (401)', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'error': 'invalid_partner_key'}), 401);
      });

      final provider = PartnerKeySessionTokenProvider(
        partnerKey: 'key-revocada',
        baseUrl: Uri.parse('https://api.evalidia.com/'),
        httpClient: client,
      );

      expect(
        () => provider.fetchSessionToken(endUserReference: 'user-123'),
        throwsA(isA<Exception>()),
      );
    });
  });
}
