import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/src/models/media_source.dart';

void main() {
  group('NetworkMediaSource', () {
    test('should create network source with URL', () {
      const source = NetworkMediaSource('https://example.com/video.mp4');

      expect(source.uri, 'https://example.com/video.mp4');
      expect(source.type, MediaSourceType.network);
      expect(source.headers, isNull);
      expect(source.drmConfig, isNull);
    });

    test('should create network source with headers', () {
      const headers = {'Authorization': 'Bearer token123'};
      const source = NetworkMediaSource(
        'https://example.com/video.mp4',
        headers: headers,
      );

      expect(source.headers, headers);
    });

    test('should create network source with DRM config', () {
      const drmConfig = DrmConfiguration(
        licenseUrl: 'https://license.example.com',
        scheme: 'widevine',
      );
      const source = NetworkMediaSource(
        'https://example.com/video.mp4',
        drmConfig: drmConfig,
      );

      expect(source.drmConfig, drmConfig);
      expect(source.drmConfig?.licenseUrl, 'https://license.example.com');
      expect(source.drmConfig?.scheme, 'widevine');
    });
  });

  group('FileMediaSource', () {
    test('should create file source with path', () {
      const source = FileMediaSource('/storage/video.mp4');

      expect(source.uri, '/storage/video.mp4');
      expect(source.type, MediaSourceType.file);
      expect(source.headers, isNull);
      expect(source.drmConfig, isNull);
    });
  });

  group('AssetMediaSource', () {
    test('should create asset source with path', () {
      const source = AssetMediaSource('assets/video.mp4');

      expect(source.uri, 'assets/video.mp4');
      expect(source.type, MediaSourceType.asset);
      expect(source.headers, isNull);
      expect(source.drmConfig, isNull);
    });
  });

  group('MediaSourceType', () {
    test('should have all expected types', () {
      expect(MediaSourceType.values, hasLength(3));
      expect(MediaSourceType.values, contains(MediaSourceType.network));
      expect(MediaSourceType.values, contains(MediaSourceType.file));
      expect(MediaSourceType.values, contains(MediaSourceType.asset));
    });
  });
}
