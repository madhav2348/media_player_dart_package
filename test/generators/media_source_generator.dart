import 'dart:math';
import 'package:advanced_media_player/src/models/media_source.dart';

/// Generator for creating random media sources for property-based testing
class MediaSourceGenerator {
  final Random _random;

  MediaSourceGenerator([int? seed]) : _random = Random(seed);

  /// Generate a random valid media source
  MediaSource generate() {
    final type = _random.nextInt(3);
    switch (type) {
      case 0:
        return generateNetworkSource();
      case 1:
        return generateFileSource();
      case 2:
        return generateAssetSource();
      default:
        return generateNetworkSource();
    }
  }

  /// Generate a random network media source
  NetworkMediaSource generateNetworkSource() {
    final protocols = ['http', 'https'];
    final domains = ['example.com', 'test.org', 'media.io'];
    final extensions = ['mp4', 'mp3', 'webm', 'm3u8'];

    final protocol = protocols[_random.nextInt(protocols.length)];
    final domain = domains[_random.nextInt(domains.length)];
    final extension = extensions[_random.nextInt(extensions.length)];
    final path = 'media/video_${_random.nextInt(1000)}.$extension';

    return NetworkMediaSource('$protocol://$domain/$path');
  }

  /// Generate a random file media source
  FileMediaSource generateFileSource() {
    final extensions = ['mp4', 'mp3', 'avi', 'mkv'];
    final extension = extensions[_random.nextInt(extensions.length)];
    final filename = 'video_${_random.nextInt(1000)}.$extension';

    return FileMediaSource('/storage/media/$filename');
  }

  /// Generate a random asset media source
  AssetMediaSource generateAssetSource() {
    final extensions = ['mp4', 'mp3'];
    final extension = extensions[_random.nextInt(extensions.length)];
    final filename = 'asset_${_random.nextInt(100)}.$extension';

    return AssetMediaSource('assets/media/$filename');
  }

  /// Generate a list of random media sources
  List<MediaSource> generateList(int count) {
    return List.generate(count, (_) => generate());
  }
}
