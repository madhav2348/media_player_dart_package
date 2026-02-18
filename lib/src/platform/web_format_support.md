# Web Platform Format Support

## Overview

The Web platform implementation uses HTML5 video/audio elements with optional HLS.js integration for adaptive streaming.

## Supported Formats

### Video Formats (Native HTML5 Support)

- **MP4** (H.264/AAC) - Widely supported across all browsers
- **WebM** (VP8/VP9/Vorbis/Opus) - Supported in Chrome, Firefox, Edge
- **Ogg** (Theora/Vorbis) - Supported in Firefox, Chrome

### Audio Formats (Native HTML5 Support)

- **MP3** - Widely supported across all browsers
- **AAC** - Supported in most modern browsers
- **WAV** - Supported across all browsers
- **FLAC** - Supported in Chrome, Firefox, Edge
- **Ogg Vorbis** - Supported in Firefox, Chrome

### Adaptive Streaming Formats

#### HLS (HTTP Live Streaming)
- **Native Support**: Safari (iOS/macOS)
- **HLS.js Support**: Chrome, Firefox, Edge (requires hls.js library)
- **Format**: .m3u8 playlists
- **Features**:
  - Adaptive bitrate streaming
  - Multiple quality levels
  - Live and VOD support

#### DASH (Dynamic Adaptive Streaming over HTTP)
- **Status**: Not yet implemented
- **Future Support**: Requires dash.js library integration
- **Format**: .mpd manifests

## HLS.js Integration

### Setup

To enable HLS support in browsers without native HLS (Chrome, Firefox, Edge), include the HLS.js library in your web application:

```html
<script src="https://cdn.jsdelivr.net/npm/hls.js@latest"></script>
```

Or install via npm:

```bash
npm install hls.js
```

### Usage

The HTML5 player automatically detects HLS streams and uses:
1. Native HLS support (Safari)
2. HLS.js (other browsers, if available)
3. Falls back to error if neither is available

### Quality Selection

When using HLS.js, quality levels are automatically detected and can be switched:

```dart
// Get available qualities
final qualities = await player.getAvailableQualities();

// Set specific quality
await player.setQuality('1'); // Index of quality level

// Enable auto quality
await player.setQuality('-1'); // -1 enables adaptive bitrate
```

## Browser Compatibility

### Desktop Browsers

| Format | Chrome | Firefox | Safari | Edge |
|--------|--------|---------|--------|------|
| MP4    | ✓      | ✓       | ✓      | ✓    |
| WebM   | ✓      | ✓       | ✗      | ✓    |
| Ogg    | ✓      | ✓       | ✗      | ✗    |
| MP3    | ✓      | ✓       | ✓      | ✓    |
| AAC    | ✓      | ✓       | ✓      | ✓    |
| HLS    | HLS.js | HLS.js  | Native | HLS.js |

### Mobile Browsers

| Format | Chrome (Android) | Safari (iOS) | Firefox (Android) |
|--------|------------------|--------------|-------------------|
| MP4    | ✓                | ✓            | ✓                 |
| WebM   | ✓                | ✗            | ✓                 |
| HLS    | HLS.js           | Native       | HLS.js            |

## CORS Considerations

For cross-origin media files, ensure proper CORS headers are set on the server:

```
Access-Control-Allow-Origin: *
Access-Control-Allow-Methods: GET, HEAD
```

The player automatically sets `crossOrigin = 'anonymous'` on video elements.

## Format Detection

The player automatically detects format based on:
1. File extension (.mp4, .m3u8, .webm, etc.)
2. URL patterns (m3u8 for HLS, mpd for DASH)
3. MIME type hints

## Limitations

### Headers
Custom HTTP headers cannot be directly set on HTML5 video elements. For authenticated streams, consider:
- Using URL-based authentication (tokens in query parameters)
- Server-side proxy with header injection

### DRM
DRM support on web requires:
- **Widevine**: Supported via Encrypted Media Extensions (EME)
- **FairPlay**: Safari only
- **PlayReady**: Edge/IE only

DRM implementation is deferred to a future phase.

## Recommendations

### For Best Compatibility
- Use MP4 (H.264/AAC) for maximum browser support
- Provide HLS for adaptive streaming with fallback to MP4

### For Optimal Performance
- Use HLS with multiple quality levels
- Enable adaptive bitrate streaming
- Implement proper buffering strategies

### For Audio-Only Content
- Use MP3 for maximum compatibility
- Consider AAC for better quality at lower bitrates
- Use HLS for live audio streaming
