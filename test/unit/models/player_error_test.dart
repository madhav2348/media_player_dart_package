import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/src/models/player_error.dart';

void main() {
  group('PlayerError', () {
    test('should create error with required fields', () {
      final timestamp = DateTime.now();
      final error = PlayerError(
        code: PlayerErrorCode.networkError,
        message: 'Network connection failed',
        timestamp: timestamp,
      );

      expect(error.code, PlayerErrorCode.networkError);
      expect(error.message, 'Network connection failed');
      expect(error.timestamp, timestamp);
      expect(error.isRecoverable, isFalse);
      expect(error.technicalDetails, isNull);
      expect(error.originalError, isNull);
    });

    test('should create error with all fields', () {
      final timestamp = DateTime.now();
      final originalError = Exception('Original error');
      final error = PlayerError(
        code: PlayerErrorCode.decodingError,
        message: 'Failed to decode media',
        technicalDetails: 'Codec not supported',
        originalError: originalError,
        timestamp: timestamp,
        isRecoverable: true,
      );

      expect(error.code, PlayerErrorCode.decodingError);
      expect(error.message, 'Failed to decode media');
      expect(error.technicalDetails, 'Codec not supported');
      expect(error.originalError, originalError);
      expect(error.timestamp, timestamp);
      expect(error.isRecoverable, isTrue);
    });

    test('should have meaningful toString', () {
      final error = PlayerError(
        code: PlayerErrorCode.sourceNotFound,
        message: 'Media not found',
        timestamp: DateTime(2024, 1, 1, 12, 0),
        isRecoverable: false,
      );

      final str = error.toString();
      expect(str, contains('PlayerError'));
      expect(str, contains('sourceNotFound'));
      expect(str, contains('Media not found'));
    });
  });

  group('PlayerErrorCode', () {
    test('should have all expected error codes', () {
      expect(PlayerErrorCode.values, hasLength(7));
      expect(PlayerErrorCode.values, contains(PlayerErrorCode.sourceNotFound));
      expect(PlayerErrorCode.values, contains(PlayerErrorCode.networkError));
      expect(PlayerErrorCode.values, contains(PlayerErrorCode.decodingError));
      expect(PlayerErrorCode.values, contains(PlayerErrorCode.drmError));
      expect(PlayerErrorCode.values, contains(PlayerErrorCode.unsupportedFormat));
      expect(PlayerErrorCode.values, contains(PlayerErrorCode.permissionDenied));
      expect(PlayerErrorCode.values, contains(PlayerErrorCode.unknown));
    });
  });
}
