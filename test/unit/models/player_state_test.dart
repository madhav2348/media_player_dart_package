import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/src/models/player_state.dart';

void main() {
  group('PlayerState', () {
    test('should have all expected states', () {
      expect(PlayerState.values, hasLength(8));
      expect(PlayerState.values, contains(PlayerState.idle));
      expect(PlayerState.values, contains(PlayerState.loading));
      expect(PlayerState.values, contains(PlayerState.ready));
      expect(PlayerState.values, contains(PlayerState.playing));
      expect(PlayerState.values, contains(PlayerState.paused));
      expect(PlayerState.values, contains(PlayerState.buffering));
      expect(PlayerState.values, contains(PlayerState.completed));
      expect(PlayerState.values, contains(PlayerState.error));
    });

    test('should be comparable', () {
      expect(PlayerState.idle == PlayerState.idle, isTrue);
      expect(PlayerState.idle == PlayerState.playing, isFalse);
    });
  });
}
