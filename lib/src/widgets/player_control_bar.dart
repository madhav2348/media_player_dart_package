import 'package:flutter/material.dart';
import '../models/player_state.dart';
import '../platform/platform_player.dart';
import 'quality_selector.dart';

/// Configuration for control bar appearance
class ControlBarConfiguration {
  final Color backgroundColor;
  final Color iconColor;
  final Color progressColor;
  final Color bufferedColor;
  final bool showQualitySelector;
  final bool showSpeedSelector;
  final bool showFullscreenButton;

  const ControlBarConfiguration({
    this.backgroundColor = Colors.black54,
    this.iconColor = Colors.white,
    this.progressColor = Colors.red,
    this.bufferedColor = Colors.white38,
    this.showQualitySelector = true,
    this.showSpeedSelector = true,
    this.showFullscreenButton = true,
  });
}

/// Player control bar widget with play/pause, seek, time display, and settings
class PlayerControlBar extends StatelessWidget {
  final PlayerState playerState;
  final Duration position;
  final Duration duration;
  final double bufferPercentage;
  final VoidCallback onPlayPause;
  final Function(Duration) onSeek;
  final VoidCallback? onFullscreen;
  final List<VideoQuality>? availableQualities;
  final VideoQuality? currentQuality;
  final Function(VideoQuality)? onQualitySelected;
  final double? playbackSpeed;
  final Function(double)? onSpeedSelected;
  final ControlBarConfiguration config;

  const PlayerControlBar({
    Key? key,
    required this.playerState,
    required this.position,
    required this.duration,
    required this.bufferPercentage,
    required this.onPlayPause,
    required this.onSeek,
    this.onFullscreen,
    this.availableQualities,
    this.currentQuality,
    this.onQualitySelected,
    this.playbackSpeed,
    this.onSpeedSelected,
    this.config = const ControlBarConfiguration(),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: config.backgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Progress bar
          _buildProgressBar(),
          const SizedBox(height: 8),
          // Controls
          Row(
            children: [
              // Play/Pause button
              IconButton(
                icon: Icon(
                  _getPlayPauseIcon(),
                  color: config.iconColor,
                ),
                onPressed: onPlayPause,
              ),
              const SizedBox(width: 8),
              // Time display
              Text(
                _formatDuration(position),
                style: TextStyle(color: config.iconColor, fontSize: 14),
              ),
              Text(
                ' / ',
                style: TextStyle(color: config.iconColor, fontSize: 14),
              ),
              Text(
                _formatDuration(duration),
                style: TextStyle(color: config.iconColor, fontSize: 14),
              ),
              const Spacer(),
              // Speed selector
              if (config.showSpeedSelector && onSpeedSelected != null)
                _buildSpeedSelector(),
              // Quality selector
              if (config.showQualitySelector &&
                  availableQualities != null &&
                  onQualitySelected != null)
                QualitySelector(
                  qualities: availableQualities!,
                  currentQuality: currentQuality,
                  onQualitySelected: onQualitySelected!,
                  textColor: config.iconColor,
                ),
              // Fullscreen button
              if (config.showFullscreenButton && onFullscreen != null)
                IconButton(
                  icon: Icon(
                    Icons.fullscreen,
                    color: config.iconColor,
                  ),
                  onPressed: onFullscreen,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    final progress = duration.inMilliseconds > 0
        ? position.inMilliseconds / duration.inMilliseconds
        : 0.0;

    return Stack(
      children: [
        // Buffered progress indicator (background)
        LinearProgressIndicator(
          value: bufferPercentage.clamp(0.0, 1.0),
          backgroundColor: Colors.white12,
          valueColor: AlwaysStoppedAnimation<Color>(config.bufferedColor),
          minHeight: 3,
        ),
        // Playback progress slider (foreground)
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            activeTrackColor: config.progressColor,
            inactiveTrackColor: Colors.transparent,
            thumbColor: config.progressColor,
          ),
          child: Slider(
            value: progress.clamp(0.0, 1.0),
            onChanged: (value) {
              final newPosition = Duration(
                milliseconds: (duration.inMilliseconds * value).round(),
              );
              onSeek(newPosition);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSpeedSelector() {
    final speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

    return PopupMenuButton<double>(
      icon: Icon(
        Icons.speed,
        color: config.iconColor,
      ),
      tooltip: 'Speed',
      onSelected: onSpeedSelected,
      itemBuilder: (context) {
        return speeds.map((speed) {
          final isSelected = playbackSpeed == speed;

          return PopupMenuItem<double>(
            value: speed,
            child: Row(
              children: [
                if (isSelected)
                  Icon(
                    Icons.check,
                    color: config.iconColor,
                    size: 20,
                  )
                else
                  const SizedBox(width: 20),
                const SizedBox(width: 8),
                Text(
                  '${speed}x',
                  style: TextStyle(
                    color: config.iconColor,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          );
        }).toList();
      },
    );
  }

  IconData _getPlayPauseIcon() {
    switch (playerState) {
      case PlayerState.playing:
        return Icons.pause;
      case PlayerState.buffering:
        return Icons.hourglass_empty;
      case PlayerState.completed:
        return Icons.replay;
      default:
        return Icons.play_arrow;
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
  }
}
