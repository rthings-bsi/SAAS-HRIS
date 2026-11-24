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
}
