import 'package:flutter/material.dart';
import '../platform/platform_player.dart';

/// Widget for selecting video quality
class QualitySelector extends StatelessWidget {
  final List<VideoQuality> qualities;
  final VideoQuality? currentQuality;
  final Function(VideoQuality) onQualitySelected;
  final Color? backgroundColor;
  final Color? textColor;

  const QualitySelector({
    Key? key,
    required this.qualities,
    required this.currentQuality,
    required this.onQualitySelected,
    this.backgroundColor,
    this.textColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VideoQuality>(
      icon: Icon(
        Icons.settings,
        color: textColor ?? Colors.white,
      ),
      tooltip: 'Quality',
      color: backgroundColor ?? Colors.black87,
      onSelected: onQualitySelected,
      itemBuilder: (context) {
        return qualities.map((quality) {
          final isSelected = currentQuality?.id == quality.id;

          return PopupMenuItem<VideoQuality>(
            value: quality,
            child: Row(
              children: [
                if (isSelected)
                  Icon(
                    Icons.check,
                    color: textColor ?? Colors.white,
                    size: 20,
                  )
                else
                  const SizedBox(width: 20),
                const SizedBox(width: 8),
                Text(
                  quality.label,
                  style: TextStyle(
                    color: textColor ?? Colors.white,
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
}
