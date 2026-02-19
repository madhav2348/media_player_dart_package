# Platform-Specific Setup Guide

This guide provides detailed setup instructions for each supported platform.

## Table of Contents

- [Android](#android)
- [iOS](#ios)
- [Web](#web)
- [Windows](#windows)
- [macOS](#macos)
- [Linux](#linux)

---

## Android

### Minimum Requirements

- Android SDK: API level 21 (Android 5.0) or higher
- Gradle: 7.0 or higher
- Kotlin: 1.7.0 or higher

### Setup Steps

#### 1. Update build.gradle

**android/app/build.gradle:**

```gradle
android {
    compileSdkVersion 33
    
    defaultConfig {
        applicationId "com.example.app"
        minSdkVersion 21
        targetSdkVersion 33
        versionCode 1
        versionName "1.0"
    }
    
    compileOptions {
        sourceCompatibility JavaVersion.VERSION_1_8
        targetCompatibility JavaVersion.VERSION_1_8
    }
    
    kotlinOptions {
        jvmTarget = '1.8'
    }
}

dependencies {
    // ExoPlayer dependencies are included automatically
}
```

#### 2. Add Permissions

**android/app/src/main/AndroidManifest.xml:**

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Required for network video playback -->
    <uses-permission android:name="android.permission.INTERNET"/>
    
    <!-- Optional: For local file access -->
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
    
    <!-- Optional: For wake lock during playback -->
    <uses-permission android:name="android.permission.WAKE_LOCK"/>
    
    <application
        android:usesCleartextTraffic="true"
        ...>
        ...
    </application>
</manifest>
```

#### 3. ProGuard Rules (if using ProGuard)

**android/app/proguard-rules.pro:**

```proguard
# ExoPlayer
-keep class com.google.android.exoplayer2.** { *; }
-dontwarn com.google.android.exoplayer2.**

# Advanced Media Player
-keep class com.example.advanced_media_player.** { *; }
```

### Picture-in-Picture Setup

For PiP support on Android 8.0+:

**android/app/src/main/AndroidManifest.xml:**

```xml
<activity
    android:name=".MainActivity"
    android:supportsPictureInPicture="true"
    android:configChanges="screenSize|smallestScreenSize|screenLayout|orientation"
    ...>
</activity>
```

### Testing

```bash
flutter run -d android
```

### Common Issues

**Issue: ExoPlayer not found**
- Ensure `minSdkVersion` is at least 21
- Clean and rebuild: `flutter clean && flutter pub get`

**Issue: Network security error**
- Add `android:usesCleartextTraffic="true"` to manifest
- Or configure network security config for specific domains

---

## iOS

### Minimum Requirements

- iOS: 12.0 or higher
- Xcode: 13.0 or higher
- Swift: 5.0 or higher

### Setup Steps

#### 1. Update Podfile

**ios/Podfile:**

```ruby
platform :ios, '12.0'

target 'Runner' do
  use_frameworks!
  use_modular_headers!

  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '12.0'
    end
  end
end
```

#### 2. Update Info.plist

**ios/Runner/Info.plist:**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- Allow HTTP connections (for development) -->
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsArbitraryLoads</key>
        <true/>
        <!-- Or specify specific domains -->
        <key>NSExceptionDomains</key>
        <dict>
            <key>example.com</key>
            <dict>
                <key>NSExceptionAllowsInsecureHTTPLoads</key>
                <true/>
                <key>NSIncludesSubdomains</key>
                <true/>
            </dict>
        </dict>
    </dict>
    
    <!-- For background audio playback -->
    <key>UIBackgroundModes</key>
    <array>
        <string>audio</string>
    </array>
    
    <!-- For Picture-in-Picture -->
    <key>UIBackgroundModes</key>
    <array>
        <string>audio</string>
    </array>
</dict>
</plist>
```

#### 3. Enable Background Modes (Optional)

In Xcode:
1. Open `ios/Runner.xcworkspace`
2. Select Runner target
3. Go to "Signing & Capabilities"
4. Click "+ Capability"
5. Add "Background Modes"
6. Check "Audio, AirPlay, and Picture in Picture"

### Picture-in-Picture Setup

PiP is supported on iOS 14.0+. No additional setup required beyond background modes.

### Testing

```bash
flutter run -d ios
```

Or open in Xcode:
```bash
open ios/Runner.xcworkspace
```

### Common Issues

**Issue: AVPlayer not loading**
- Check Info.plist for App Transport Security settings
- Verify iOS deployment target is 12.0+

**Issue: PiP not working**
- Ensure iOS version is 14.0+
- Verify background modes are enabled
- Check that audio session is configured

---

## Web

### Minimum Requirements

- Modern browsers (Chrome 90+, Firefox 88+, Safari 14+, Edge 90+)
- Flutter Web support enabled

### Setup Steps

#### 1. Add HLS.js for HLS Support

**web/index.html:**

```html
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Advanced Media Player</title>
    
    <!-- Add HLS.js for HLS stream support -->
    <script src="https://cdn.jsdelivr.net/npm/hls.js@latest"></script>
</head>
<body>
    <script src="main.dart.js" type="application/javascript"></script>
</body>
</html>
```

#### 2. CORS Configuration

For network videos, ensure your server supports CORS:

**Server-side headers:**
```
Access-Control-Allow-Origin: *
Access-Control-Allow-Methods: GET, HEAD, OPTIONS
Access-Control-Allow-Headers: Range
```

#### 3. HTTPS Requirement

For production, serve your app over HTTPS to avoid mixed content issues.

### Supported Formats

| Format | Native Support | Requires Library |
|--------|----------------|------------------|
| MP4    | ✓              | -                |
| WebM   | ✓              | -                |
| HLS    | Safari only    | hls.js           |
| DASH   | ✗              | dash.js (future) |

### Testing

```bash
flutter run -d chrome
```

Or build for production:
```bash
flutter build web
```

### Common Issues

**Issue: HLS not playing**
- Ensure hls.js is loaded in index.html
- Check browser console for errors
- Verify CORS headers on media server

**Issue: Video not loading**
- Check CORS configuration
- Verify video URL is accessible
- Check browser console for errors

**Issue: Controls not showing**
- Ensure video element has controls attribute
- Check CSS z-index conflicts

---

## Windows

### Minimum Requirements

- Windows 10 or higher
- Visual Studio 2019 or higher with C++ desktop development tools
- Flutter Windows support enabled

### Setup Steps

#### 1. Enable Windows Support

```bash
flutter config --enable-windows-desktop
```

#### 2. Build Configuration

**windows/CMakeLists.txt:**

```cmake
cmake_minimum_required(VERSION 3.14)
project(advanced_media_player_example LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Flutter configuration
include(flutter/generated_plugins.cmake)
```

#### 3. Dependencies

The plugin uses Windows Media Foundation, which is included in Windows 10+. No additional dependencies required.

### Testing

```bash
flutter run -d windows
```

Or build:
```bash
flutter build windows
```

### Common Issues

**Issue: Build fails**
- Ensure Visual Studio C++ tools are installed
- Run `flutter doctor` to check setup
- Clean and rebuild: `flutter clean && flutter pub get`

**Issue: Video not playing**
- Check codec support (H.264 recommended)
- Verify file path or URL is correct
- Check Windows Media Feature Pack is installed

---

## macOS

### Minimum Requirements

- macOS 10.13 or higher
- Xcode 13.0 or higher
- Flutter macOS support enabled

### Setup Steps

#### 1. Enable macOS Support

```bash
flutter config --enable-macos-desktop
```

#### 2. Update Podfile

**macos/Podfile:**

```ruby
platform :osx, '10.13'

target 'Runner' do
  use_frameworks!
  use_modular_headers!

  flutter_install_all_macos_pods File.dirname(File.realpath(__FILE__))
end
```

#### 3. Update Entitlements

**macos/Runner/DebugProfile.entitlements:**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- Network access -->
    <key>com.apple.security.network.client</key>
    <true/>
    
    <!-- File access (if needed) -->
    <key>com.apple.security.files.user-selected.read-only</key>
    <true/>
    
    <!-- Disable sandbox for development -->
    <key>com.apple.security.app-sandbox</key>
    <true/>
</dict>
</plist>
```

**macos/Runner/Release.entitlements:**

Same as DebugProfile.entitlements

### Testing

```bash
flutter run -d macos
```

Or build:
```bash
flutter build macos
```

### Common Issues

**Issue: Network access denied**
- Check entitlements for network client permission
- Verify App Sandbox settings

**Issue: AVPlayer not loading**
- Check file permissions
- Verify URL is accessible
- Check macOS version compatibility

---

## Linux

### Minimum Requirements

- Ubuntu 18.04 or higher (or equivalent)
- GStreamer 1.0 or higher
- Flutter Linux support enabled

### Setup Steps

#### 1. Enable Linux Support

```bash
flutter config --enable-linux-desktop
```

#### 2. Install Dependencies

**Ubuntu/Debian:**

```bash
sudo apt-get update
sudo apt-get install -y \
    clang \
    cmake \
    ninja-build \
    pkg-config \
    libgtk-3-dev \
    libgstreamer1.0-dev \
    libgstreamer-plugins-base1.0-dev \
    gstreamer1.0-plugins-good \
    gstreamer1.0-plugins-bad
```

**Fedora:**

```bash
sudo dnf install -y \
    clang \
    cmake \
    ninja-build \
    gtk3-devel \
    gstreamer1-devel \
    gstreamer1-plugins-base-devel \
    gstreamer1-plugins-good \
    gstreamer1-plugins-bad-free
```

#### 3. Build Configuration

**linux/CMakeLists.txt:**

```cmake
cmake_minimum_required(VERSION 3.10)
project(advanced_media_player_example LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 14)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# GStreamer
find_package(PkgConfig REQUIRED)
pkg_check_modules(GSTREAMER REQUIRED gstreamer-1.0)

include_directories(${GSTREAMER_INCLUDE_DIRS})
link_directories(${GSTREAMER_LIBRARY_DIRS})
```

### Testing

```bash
flutter run -d linux
```

Or build:
```bash
flutter build linux
```

### Common Issues

**Issue: GStreamer not found**
- Install GStreamer development packages
- Run `pkg-config --modversion gstreamer-1.0` to verify

**Issue: Build fails**
- Ensure all dependencies are installed
- Check CMake version (3.10+)
- Run `flutter doctor` to check setup

**Issue: Video not playing**
- Install additional GStreamer plugins
- Check codec support
- Verify file format compatibility

---

## Cross-Platform Testing

### Test on All Platforms

```bash
# Android
flutter run -d android

# iOS
flutter run -d ios

# Web
flutter run -d chrome

# Windows
flutter run -d windows

# macOS
flutter run -d macos

# Linux
flutter run -d linux
```

### Platform-Specific Code

Use platform checks when needed:

```dart
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

if (kIsWeb) {
  // Web-specific code
} else if (Platform.isAndroid) {
  // Android-specific code
} else if (Platform.isIOS) {
  // iOS-specific code
} else if (Platform.isWindows) {
  // Windows-specific code
} else if (Platform.isMacOS) {
  // macOS-specific code
} else if (Platform.isLinux) {
  // Linux-specific code
}
```

---

## Troubleshooting

### General Issues

**Issue: Plugin not found**
```bash
flutter clean
flutter pub get
flutter run
```

**Issue: Build errors**
```bash
flutter doctor -v
# Fix any issues reported
flutter clean
flutter pub get
```

### Platform-Specific Logs

**Android:**
```bash
adb logcat | grep -i flutter
```

**iOS:**
```bash
# In Xcode, view console output
```

**Web:**
- Open browser developer console (F12)

**Desktop:**
- Check terminal output during `flutter run`

---

## Performance Optimization

### Android

- Use ProGuard for release builds
- Enable R8 optimization
- Test on various API levels

### iOS

- Enable bitcode for App Store
- Test on various iOS versions
- Profile with Instruments

### Web

- Minimize bundle size
- Use CDN for libraries
- Enable caching

### Desktop

- Optimize native dependencies
- Test on target OS versions
- Profile memory usage

---

## Next Steps

- Review [API Documentation](API_DOCUMENTATION.md)
- Check [Examples](example/)
- Read [Migration Guide](MIGRATION_GUIDE.md)
