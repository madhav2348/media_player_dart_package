import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/src/core/subtitle_engine.dart';
import 'package:advanced_media_player/src/widgets/subtitle_overlay.dart';

void main() {
  group('SubtitleOverlay', () {
    Widget buildTestWidget(StreamController<SubtitleCue?> controller, {SubtitleStyle? style, EdgeInsets? padding}) {
      return MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              SubtitleOverlay(
                cueStream: controller.stream,
                style: style,
                padding: padding ?? const EdgeInsets.all(16.0),
              ),
            ],
          ),
        ),
      );
    }

    testWidgets('displays subtitle when cue is active', (tester) async {
      final controller = StreamController<SubtitleCue?>();

      await tester.pumpWidget(buildTestWidget(controller));

      // Initially no subtitle
      expect(find.text('Test subtitle'), findsNothing);

      // Add a subtitle cue
      controller.add(const SubtitleCue(
        startTime: Duration(seconds: 0),
        endTime: Duration(seconds: 5),
        text: 'Test subtitle',
      ));

      await tester.pump();

      // Subtitle should be displayed
      expect(find.text('Test subtitle'), findsOneWidget);

      await controller.close();
    });

    testWidgets('hides subtitle when cue is null', (tester) async {
      final controller = StreamController<SubtitleCue?>();

      await tester.pumpWidget(buildTestWidget(controller));

      // Add a subtitle cue
      controller.add(const SubtitleCue(
        startTime: Duration(seconds: 0),
        endTime: Duration(seconds: 5),
        text: 'Test subtitle',
      ));

      await tester.pumpAndSettle();
      expect(find.text('Test subtitle'), findsOneWidget);

      // Remove subtitle
      controller.add(null);
      await tester.pumpAndSettle();

      expect(find.text('Test subtitle'), findsNothing);

      await controller.close();
    });

    testWidgets('applies custom style', (tester) async {
      final controller = StreamController<SubtitleCue?>();
      const customStyle = SubtitleStyle(
        textColor: Colors.red,
        backgroundColor: Colors.blue,
        fontSize: 20.0,
      );

      await tester.pumpWidget(buildTestWidget(controller, style: customStyle));

      controller.add(const SubtitleCue(
        startTime: Duration(seconds: 0),
        endTime: Duration(seconds: 5),
        text: 'Styled subtitle',
      ));

      await tester.pump();

      final textWidget = tester.widget<Text>(find.text('Styled subtitle'));
      expect(textWidget.style?.color, Colors.red);
      expect(textWidget.style?.fontSize, 20.0);

      final container = tester.widget<Container>(
        find.ancestor(
          of: find.text('Styled subtitle'),
          matching: find.byType(Container),
        ).first,
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, Colors.blue);

      await controller.close();
    });

    testWidgets('applies cue-specific style over widget style', (tester) async {
      final controller = StreamController<SubtitleCue?>();
      const widgetStyle = SubtitleStyle(
        textColor: Colors.red,
        fontSize: 20.0,
      );
      const cueStyle = SubtitleStyle(
        textColor: Colors.green,
        fontSize: 24.0,
      );

      await tester.pumpWidget(buildTestWidget(controller, style: widgetStyle));

      controller.add(const SubtitleCue(
        startTime: Duration(seconds: 0),
        endTime: Duration(seconds: 5),
        text: 'Cue styled subtitle',
        style: cueStyle,
      ));

      await tester.pump();

      final textWidget = tester.widget<Text>(find.text('Cue styled subtitle'));
      expect(textWidget.style?.color, Colors.green);
      expect(textWidget.style?.fontSize, 24.0);

      await controller.close();
    });

    testWidgets('displays multi-line subtitles', (tester) async {
      final controller = StreamController<SubtitleCue?>();

      await tester.pumpWidget(buildTestWidget(controller));

      controller.add(const SubtitleCue(
        startTime: Duration(seconds: 0),
        endTime: Duration(seconds: 5),
        text: 'First line\nSecond line\nThird line',
      ));

      await tester.pump();

      expect(find.text('First line\nSecond line\nThird line'), findsOneWidget);

      await controller.close();
    });

    testWidgets('respects custom padding', (tester) async {
      final controller = StreamController<SubtitleCue?>();
      const customPadding = EdgeInsets.all(32.0);

      await tester.pumpWidget(buildTestWidget(controller, padding: customPadding));

      controller.add(const SubtitleCue(
        startTime: Duration(seconds: 0),
        endTime: Duration(seconds: 5),
        text: 'Padded subtitle',
      ));

      await tester.pump();

      final positioned = tester.widget<Positioned>(
        find.ancestor(
          of: find.text('Padded subtitle'),
          matching: find.byType(Positioned),
        ),
      );

      expect(positioned.left, customPadding.left);
      expect(positioned.right, customPadding.right);
      expect(positioned.bottom, customPadding.bottom);

      await controller.close();
    });

    testWidgets('updates subtitle when cue changes', (tester) async {
      final controller = StreamController<SubtitleCue?>();

      await tester.pumpWidget(buildTestWidget(controller));

      controller.add(const SubtitleCue(
        startTime: Duration(seconds: 0),
        endTime: Duration(seconds: 5),
        text: 'First subtitle',
      ));

      await tester.pumpAndSettle();
      expect(find.text('First subtitle'), findsOneWidget);

      controller.add(const SubtitleCue(
        startTime: Duration(seconds: 5),
        endTime: Duration(seconds: 10),
        text: 'Second subtitle',
      ));

      await tester.pumpAndSettle();
      expect(find.text('First subtitle'), findsNothing);
      expect(find.text('Second subtitle'), findsOneWidget);

      await controller.close();
    });

    testWidgets('uses default style when no style provided', (tester) async {
      final controller = StreamController<SubtitleCue?>();

      await tester.pumpWidget(buildTestWidget(controller));

      controller.add(const SubtitleCue(
        startTime: Duration(seconds: 0),
        endTime: Duration(seconds: 5),
        text: 'Default styled subtitle',
      ));

      await tester.pump();

      final textWidget = tester.widget<Text>(find.text('Default styled subtitle'));
      expect(textWidget.style?.color, Colors.white);
      expect(textWidget.style?.fontSize, 16.0);
      expect(textWidget.textAlign, TextAlign.center);

      await controller.close();
    });
  });
}
