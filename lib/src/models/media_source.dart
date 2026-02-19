/// Type of media source
enum MediaSourceType {
  /// Network URL (HTTP/HTTPS)
  network,

  /// Local file path
  file,

  /// Flutter asset
  asset,
}

/// Configuration for DRM-protected content
class DrmConfiguration {
  /// DRM license server URL
  final String licenseUrl;

  /// Additional headers for license requests
  final Map<String, String>? headers;

  /// DRM scheme (e.g., 'widevine', 'fairplay')
  final String scheme;

  const DrmConfiguration({
    required this.licenseUrl,
    this.headers,
    required this.scheme,
  });
}

/// Abstract base class for media sources
abstract class MediaSource {
  /// URI of the media source
  String get uri;

  /// Type of media source
  MediaSourceType get type;

  /// HTTP headers for network requests (optional)
  Map<String, String>? get headers;

  /// DRM configuration (optional)
  DrmConfiguration? get drmConfig;

  /// Title of the media (optional, used for casting)
  String? get title;
}

/// Network media source (HTTP/HTTPS URL)
class NetworkMediaSource implements MediaSource {
  final String url;

  @override
  final Map<String, String>? headers;

  @override
  final DrmConfiguration? drmConfig;

  @override
  final String? title;

  const NetworkMediaSource(
    this.url, {
    this.headers,
    this.drmConfig,
    this.title,
  });

  @override
  String get uri => url;

  @override
  MediaSourceType get type => MediaSourceType.network;
}

/// Local file media source
class FileMediaSource implements MediaSource {
  final String filePath;

  @override
  final String? title;

  const FileMediaSource(this.filePath, {this.title});

  @override
  String get uri => filePath;

  @override
  MediaSourceType get type => MediaSourceType.file;

  @override
  Map<String, String>? get headers => null;

  @override
  DrmConfiguration? get drmConfig => null;
}

/// Flutter asset media source
class AssetMediaSource implements MediaSource {
  final String assetPath;

  @override
  final String? title;

  const AssetMediaSource(this.assetPath, {this.title});

  @override
  String get uri => assetPath;

  @override
  MediaSourceType get type => MediaSourceType.asset;

  @override
  Map<String, String>? get headers => null;

  @override
  DrmConfiguration? get drmConfig => null;
}
