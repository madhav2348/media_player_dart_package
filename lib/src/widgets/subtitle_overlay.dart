import 'package:flutter/material.dart';
import '../core/subtitle_engine.dart';

/// Widget that renders subtitle text over video
class SubtitleOverlay extends StatelessWidget {
  final Stream<SubtitleCue?> cueStream;
  final SubtitleStyle? style;
  final EdgeInsets padding;

  const SubtitleOverlay({
    Key? key,
    required this.cueStream,
    this.style,
    this.padding = const EdgeInsets.all(16.0),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<SubtitleCue?>(
      stream: cueStream,
      builder: (context, snapshot) {
        final cue = snapshot.data;

        if (cue == null) {
          return const SizedBox.shrink();
        }

        final effectiveStyle = cue.style ?? style ?? SubtitleStyle.defaultStyle;

        return Positioned(
          left: padding.left,
          right: padding.right,
          bottom: padding.bottom,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: effectiveStyle.backgroundColor ?? Colors.black54,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              cue.text,
              textAlign: effectiveStyle.alignment ?? TextAlign.center,
              style: TextStyle(
                color: effectiveStyle.textColor ?? Colors.white,
                fontSize: effectiveStyle.fontSize ?? 16.0,
                fontWeight: effectiveStyle.fontWeight ?? FontWeight.normal,
                fontFamily: effectiveStyle.fontFamily,
                shadows: const [
                  Shadow(
                    offset: Offset(1, 1),
                    blurRadius: 2,
                    color: Colors.black,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
