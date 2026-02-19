import 'package:flutter/material.dart';
import '../controller/advanced_media_player_controller.dart';
import '../models/player_state.dart';
import 'player_control_bar.dart';
import 'subtitle_overlay.dart';

/// Configuration for player UI
class PlayerUIConfiguration {
  final bool showControls;
  final bool autoHideControls;
  final Duration controlsHideDelay;
  final Color backgroundColor;

  const PlayerUIConfiguration({
    this.showControls = true,
    this.autoHideControls = true,
    this.controlsHideDelay = const Duration(seconds: 3),
    this.backgroundColor = Colors.black,
  });
}

/// Main player widget with video surface and controls
class AdvancedMediaPlayerWidget extends StatefulWidget {
  final AdvancedMediaPlayerController controller;
  final Widget? customControls;
  final PlayerUIConfiguration? uiConfig;
  final Widget? placeholder;

  const AdvancedMediaPlayerWidget({
    Key? key,
    required this.controller,
    this.customControls,
    this.uiConfig,
    this.placeholder,
  }) : super(key: key);

  @override
  State<AdvancedMediaPlayerWidget> createState() =>
      _AdvancedMediaPlayerWidgetState();
}

class _AdvancedMediaPlayerWidgetState
    extends State<AdvancedMediaPlayerWidget> with WidgetsBindingObserver {
  bool _controlsVisible = true;
  double _lastVisibilityFraction = 1.0;

  @override
  void initState() {
    super.initState();
    _startControlsTimer();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    // Update visibility when metrics change (e.g., keyboard appears)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateVisibility();
    });
  }

  void _updateVisibility() {
    if (!mounted) return;
    
    // Get the render box to calculate visibility
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final size = renderBox.size;
    final position = renderBox.localToGlobal(Offset.zero);
    
    // Get screen size
    final screenSize = MediaQuery.of(context).size;
    
    // Calculate visible area
    final visibleLeft = position.dx.clamp(0.0, screenSize.width);
    final visibleTop = position.dy.clamp(0.0, screenSize.height);
    final visibleRight = (position.dx + size.width).clamp(0.0, screenSize.width);
    final visibleBottom = (position.dy + size.height).clamp(0.0, screenSize.height);
    
    final visibleWidth = (visibleRight - visibleLeft).clamp(0.0, size.width);
    final visibleHeight = (visibleBottom - visibleTop).clamp(0.0, size.height);
    
    final visibleArea = visibleWidth * visibleHeight;
    final totalArea = size.width * size.height;
    
    final visibilityFraction = totalArea > 0 ? visibleArea / totalArea : 0.0;
    
    // Only update if visibility changed significantly (more than 5%)
    if ((visibilityFraction - _lastVisibilityFraction).abs() > 0.05) {
      _lastVisibilityFraction = visibilityFraction;
      widget.controller.updateVisibility(visibilityFraction);
    }
  }

  void _startControlsTimer() {
    final config = widget.uiConfig ?? const PlayerUIConfiguration();
    if (config.autoHideControls) {
      Future.delayed(config.controlsHideDelay, () {
        if (mounted) {
          setState(() {
            _controlsVisible = false;
          });
        }
      });
    }
  }

  void _toggleControls() {
    setState(() {
      _controlsVisible = !_controlsVisible;
    });
    if (_controlsVisible) {
      _startControlsTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.uiConfig ?? const PlayerUIConfiguration();

    // Update visibility after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateVisibility();
    });

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        // Update visibility when scrolling
        _updateVisibility();
        return false;
      },
      child: GestureDetector(
        onTap: _toggleControls,
        child: Container(
          color: config.backgroundColor,
          child: Stack(
            children: [
              // Video surface placeholder
              Center(
                child: widget.placeholder ??
                    StreamBuilder<PlayerState>(
                      stream: widget.controller.playerStateStream,
                      builder: (context, snapshot) {
                        final state = snapshot.data ?? PlayerState.idle;

                        if (state == PlayerState.loading ||
                            state == PlayerState.buffering) {
                          return const CircularProgressIndicator();
                        }

                        if (state == PlayerState.error) {
                          return const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 64,
                          );
                        }

                        return const Icon(
                          Icons.play_circle_outline,
                          color: Colors.white,
                          size: 64,
                        );
                      },
                    ),
              ),

              // Subtitle overlay
              StreamBuilder<PlayerState>(
                stream: widget.controller.playerStateStream,
                builder: (context, snapshot) {
                  final state = snapshot.data ?? PlayerState.idle;
                  if (state == PlayerState.playing || state == PlayerState.paused) {
                    return SubtitleOverlay(
                      cueStream: widget.controller.subtitleCueStream,
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),

              // Controls
              if (config.showControls && _controlsVisible)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: widget.customControls ?? _buildDefaultControls(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultControls() {
    return StreamBuilder<PlayerState>(
      stream: widget.controller.playerStateStream,
      builder: (context, stateSnapshot) {
        return StreamBuilder<Duration>(
          stream: widget.controller.positionStream,
          builder: (context, positionSnapshot) {
            return StreamBuilder<Duration>(
              stream: widget.controller.durationStream,
              builder: (context, durationSnapshot) {
                return StreamBuilder<double>(
                  stream: widget.controller.bufferPercentageStream,
                  builder: (context, bufferSnapshot) {
                    return PlayerControlBar(
                      playerState: stateSnapshot.data ?? PlayerState.idle,
                      position: positionSnapshot.data ?? Duration.zero,
                      duration: durationSnapshot.data ?? Duration.zero,
                      bufferPercentage: bufferSnapshot.data ?? 0.0,
                      onPlayPause: () {
                        final state = stateSnapshot.data ?? PlayerState.idle;
                        if (state == PlayerState.playing) {
                          widget.controller.pause();
                        } else {
                          widget.controller.play();
                        }
                      },
                      onSeek: (position) {
                        widget.controller.seekTo(position);
                      },
                      onFullscreen: () {
                        widget.controller.toggleFullscreen();
                      },
                      availableQualities: widget.controller.availableQualities,
                      currentQuality: widget.controller.currentQuality,
                      onQualitySelected: widget.controller.setQuality,
                      playbackSpeed: widget.controller.playbackSpeed,
                      onSpeedSelected: (speed) {
                        widget.controller.setPlaybackSpeed(speed);
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
