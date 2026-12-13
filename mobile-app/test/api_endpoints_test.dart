import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/constants/api_endpoints.dart';

void main() {
  group('ApiEndpoints.resolveBaseUrl', () {
    test('uses 10.0.2.2 on Android when BASE_URL is not overridden', () {
      expect(
        ApiEndpoints.resolveBaseUrl(
          definedBaseUrl: '',
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        ApiEndpoints.defaultEmulatorUrl,
      );
    });

    test('uses 127.0.0.1 on Web regardless of host platform', () {
      expect(
        ApiEndpoints.resolveBaseUrl(
          definedBaseUrl: '',
          isWeb: true,
          platform: TargetPlatform.android,
        ),
        ApiEndpoints.defaultLocalhostUrl,
      );
      expect(
        ApiEndpoints.resolveBaseUrl(
          definedBaseUrl: '',
          isWeb: true,
          platform: TargetPlatform.windows,
        ),
        ApiEndpoints.defaultLocalhostUrl,
      );
    });

    test('uses 127.0.0.1 on iOS and desktop platforms', () {
      for (final platform in [
        TargetPlatform.iOS,
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
      ]) {
        expect(
          ApiEndpoints.resolveBaseUrl(
            definedBaseUrl: '',
            isWeb: false,
            platform: platform,
          ),
          ApiEndpoints.defaultLocalhostUrl,
        );
      }
    });

    test('respects BASE_URL override and strips trailing slash', () {
      expect(
        ApiEndpoints.resolveBaseUrl(
          definedBaseUrl: '  https://api-hris.rickysatria.web.id/api/v1/  ',
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        'https://api-hris.rickysatria.web.id/api/v1',
      );
    });
  });

  group('ApiEndpoints.resolveMediaUrl', () {
    test('routes relative /storage paths through /api/v1/media for CORS safety', () {
      expect(
        ApiEndpoints.resolveMediaUrl(
          '/storage/1/avatars/avatar.jpg',
          apiBaseUrl: 'http://127.0.0.1:8000/api/v1',
        ),
        'http://127.0.0.1:8000/api/v1/media/1/avatars/avatar.jpg',
      );
      expect(
        ApiEndpoints.resolveMediaUrl(
          '/storage/1/avatars/avatar.jpg',
          apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
        ),
        'http://10.0.2.2:8000/api/v1/media/1/avatars/avatar.jpg',
      );
    });

    test('rewrites local or same-host /storage URLs to active /api/v1/media endpoint', () {
      expect(
        ApiEndpoints.resolveMediaUrl(
          'http://127.0.0.1:8000/storage/1/overtimes/proof.png',
          apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
        ),
        'http://10.0.2.2:8000/api/v1/media/1/overtimes/proof.png',
      );
      expect(
        ApiEndpoints.resolveMediaUrl(
          'https://api-hris.rickysatria.web.id/storage/1/avatars/a.jpg',
          apiBaseUrl: 'https://api-hris.rickysatria.web.id/api/v1/',
        ),
        'https://api-hris.rickysatria.web.id/api/v1/media/1/avatars/a.jpg',
      );
    });

    test('preserves external URLs and returns null for empty inputs', () {
      expect(
        ApiEndpoints.resolveMediaUrl(
          'https://cdn.example.com/storage/avatar.jpg',
          apiBaseUrl: 'http://127.0.0.1:8000/api/v1',
        ),
        'https://cdn.example.com/storage/avatar.jpg',
      );
      expect(ApiEndpoints.resolveMediaUrl('   '), isNull);
      expect(ApiEndpoints.resolveMediaUrl(null), isNull);
    });
  });
}
