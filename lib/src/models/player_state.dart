/// Represents the current state of the media player
enum PlayerState {
  /// Player is not initialized
  idle,

  /// Player is loading media
  loading,

  /// Player is ready to play
  ready,

  /// Player is currently playing
  playing,

  /// Player is paused
  paused,

  /// Player is buffering data
  buffering,

  /// Playback has completed
  completed,

  /// An error has occurred
  error,
}
