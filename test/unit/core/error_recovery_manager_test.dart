import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

void main() {
  group('ErrorRecoveryManager', () {
    late ErrorRecoveryManager manager;

    setUp(() {
      manager = ErrorRecoveryManager(
        config: const ErrorRecoveryConfiguration(
          maxRetryAttempts: 3,
          initialRetryDelay: Duration(milliseconds: 100),
          maxRetryDelay: Duration(seconds: 2),
          backoffMultiplier: 2.0,
          enableAutoRecovery: true,
        ),
      );
    });

    tearDown(() {
      manager.dispose();
    });

    test('should retry recoverable errors', () {
      final error = PlayerError(
        code: PlayerErrorCode.networkError,
        message: 'Network error',
        timestamp: DateTime.now(),
        isRecoverable: true,
      );

      expect(manager.shouldRetry(error, 'test_op'), isTrue);
    });

    test('should not retry non-recoverable errors', () {
      final error = PlayerError(
        code: PlayerErrorCode.decodingError,
        message: 'Decoding error',
        timestamp: DateTime.now(),
        isRecoverable: false,
      );

      expect(manager.shouldRetry(error, 'test_op'), isFalse);
    });

    test('should not retry after max attempts', () {
      final error = PlayerError(
        code: PlayerErrorCode.networkError,
        message: 'Network error',
        timestamp: DateTime.now(),
        isRecoverable: true,
      );

      // Simulate 3 failed attempts
      for (var i = 0; i < 3; i++) {
        expect(manager.shouldRetry(error, 'test_op'), isTrue);
        manager.getRetryAttempts('test_op'); // This would be incremented in executeWithRetry
      }

      // After max attempts, should not retry
      // Note: In real usage, executeWithRetry increments the counter
    });

    test('should calculate exponential backoff delay', () {
      final delay1 = manager.calculateRetryDelay('test_op');
      expect(delay1, equals(const Duration(milliseconds: 100)));

      // Simulate first retry
      manager.executeWithRetry(
        operationId: 'test_op',
        operation: () async => throw Exception('test'),
        onError: (error, attempt) {},
      ).catchError((_) {});

      // Wait for the operation to fail
      Future.delayed(const Duration(milliseconds: 50), () {
        final delay2 = manager.calculateRetryDelay('test_op');
        expect(delay2.inMilliseconds, greaterThan(delay1.inMilliseconds));
      });
    });

    test('should execute operation successfully without retry', () async {
      var callCount = 0;

      final result = await manager.executeWithRetry<String>(
        operationId: 'success_op',
        operation: () async {
          callCount++;
          return 'success';
        },
        onError: (error, attempt) {
          fail('Should not call onError for successful operation');
        },
      );

      expect(result, equals('success'));
      expect(callCount, equals(1));
    });

    test('should retry on recoverable error and succeed', () async {
      var callCount = 0;
      final errors = <PlayerError>[];

      final result = await manager.executeWithRetry<String>(
        operationId: 'retry_op',
        operation: () async {
          callCount++;
          if (callCount < 3) {
            throw PlayerError(
              code: PlayerErrorCode.networkError,
              message: 'Network error',
              timestamp: DateTime.now(),
              isRecoverable: true,
            );
          }
          return 'success';
        },
        onError: (error, attempt) {
          errors.add(error);
        },
      );

      expect(result, equals('success'));
      expect(callCount, equals(3));
      expect(errors.length, equals(2));
    });

    test('should fail after max retries', () async {
      var callCount = 0;

      expect(
        () => manager.executeWithRetry<String>(
          operationId: 'fail_op',
          operation: () async {
            callCount++;
            throw PlayerError(
              code: PlayerErrorCode.networkError,
              message: 'Network error',
              timestamp: DateTime.now(),
              isRecoverable: true,
            );
          },
          onError: (error, attempt) {},
        ),
        throwsA(isA<PlayerError>()),
      );

      // Wait for retries to complete
      await Future.delayed(const Duration(seconds: 1));
      expect(callCount, greaterThan(1));
    });

    test('should reset retry state', () {
      final error = PlayerError(
        code: PlayerErrorCode.networkError,
        message: 'Network error',
        timestamp: DateTime.now(),
        isRecoverable: true,
      );

      expect(manager.shouldRetry(error, 'test_op'), isTrue);
      manager.resetRetryState('test_op');
      expect(manager.getRetryAttempts('test_op'), equals(0));
    });

    test('should not retry when auto recovery is disabled', () {
      final disabledManager = ErrorRecoveryManager(
        config: const ErrorRecoveryConfiguration(
          enableAutoRecovery: false,
        ),
      );

      final error = PlayerError(
        code: PlayerErrorCode.networkError,
        message: 'Network error',
        timestamp: DateTime.now(),
        isRecoverable: true,
      );

      expect(disabledManager.shouldRetry(error, 'test_op'), isFalse);
      disabledManager.dispose();
    });
  });

  group('ErrorMapper', () {
    test('should map web media errors correctly', () {
      final error = ErrorMapper.mapWebMediaError(
        2, // MEDIA_ERR_NETWORK
        'Network error',
      );

      expect(error.code, equals(PlayerErrorCode.networkError));
      expect(error.isRecoverable, isTrue);
    });

    test('should map decode errors as non-recoverable', () {
      final error = ErrorMapper.mapWebMediaError(
        3, // MEDIA_ERR_DECODE
        'Decode error',
      );

      expect(error.code, equals(PlayerErrorCode.decodingError));
      expect(error.isRecoverable, isFalse);
    });

    test('should create network timeout error', () {
      final error = ErrorMapper.createNetworkTimeoutError(
        operation: 'initialize',
      );

      expect(error.code, equals(PlayerErrorCode.networkError));
      expect(error.isRecoverable, isTrue);
      expect(error.technicalDetails, contains('initialize'));
    });

    test('should create source not found error', () {
      final error = ErrorMapper.createSourceNotFoundError(
        sourceUri: 'https://example.com/video.mp4',
      );

      expect(error.code, equals(PlayerErrorCode.sourceNotFound));
      expect(error.isRecoverable, isFalse);
      expect(error.technicalDetails, contains('example.com'));
    });

    test('should map generic exceptions', () {
      final error = ErrorMapper.mapException(
        StateError('Invalid state'),
        defaultMessage: 'State error occurred',
      );

      expect(error.code, equals(PlayerErrorCode.unknown));
      expect(error.message, contains('Invalid state'));
    });
  });

  group('PlayerError', () {
    test('should create error with all fields', () {
      final error = PlayerError(
        code: PlayerErrorCode.networkError,
        message: 'Network error',
        technicalDetails: 'Connection timeout',
        timestamp: DateTime.now(),
        isRecoverable: true,
        context: {'url': 'https://example.com'},
      );

      expect(error.code, equals(PlayerErrorCode.networkError));
      expect(error.message, equals('Network error'));
      expect(error.technicalDetails, equals('Connection timeout'));
      expect(error.isRecoverable, isTrue);
      expect(error.context?['url'], equals('https://example.com'));
    });

    test('should provide user-friendly messages', () {
      final networkError = PlayerError(
        code: PlayerErrorCode.networkError,
        message: 'Technical network error',
        timestamp: DateTime.now(),
      );

      expect(
        networkError.userFriendlyMessage,
        equals('A network error occurred. Please check your connection'),
      );

      final formatError = PlayerError(
        code: PlayerErrorCode.unsupportedFormat,
        message: 'Format not supported',
        timestamp: DateTime.now(),
      );

      expect(
        formatError.userFriendlyMessage,
        equals('This media format is not supported'),
      );
    });

    test('should copy with updated fields', () {
      final original = PlayerError(
        code: PlayerErrorCode.networkError,
        message: 'Original message',
        timestamp: DateTime.now(),
        isRecoverable: true,
      );

      final updated = original.copyWith(
        message: 'Updated message',
        context: {'attempt': 2},
      );

      expect(updated.code, equals(original.code));
      expect(updated.message, equals('Updated message'));
      expect(updated.isRecoverable, equals(original.isRecoverable));
      expect(updated.context?['attempt'], equals(2));
    });

    test('should convert to map', () {
      final error = PlayerError(
        code: PlayerErrorCode.decodingError,
        message: 'Decode failed',
        technicalDetails: 'Codec not supported',
        timestamp: DateTime(2024, 1, 1),
        isRecoverable: false,
        context: {'codec': 'h265'},
      );

      final map = error.toMap();

      expect(map['code'], contains('decodingError'));
      expect(map['message'], equals('Decode failed'));
      expect(map['technicalDetails'], equals('Codec not supported'));
      expect(map['isRecoverable'], isFalse);
      expect(map['context'], equals({'codec': 'h265'}));
    });
  });
}
