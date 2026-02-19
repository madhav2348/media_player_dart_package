import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FullscreenController', () {
    late FullscreenController controller;

    setUp(() {
      controller = FullscreenController();
    });

    tearDown(() async {
      await controller.dispose();
    });

    test('initial state should be normal', () {
      expect(controller.state, FullscreenState.normal);
      expect(controller.isFullscreen, false);
    });

    test('enterFullscreen should change state to fullscreen', () async {
      await controller.enterFullscreen();
      expect(controller.state, FullscreenState.fullscreen);
      expect(controller.isFullscreen, true);
    });

    test('exitFullscreen should change state to normal', () async {
      await controller.enterFullscreen();
      await controller.exitFullscreen();
      expect(controller.state, FullscreenState.normal);
      expect(controller.isFullscreen, false);
    });

    test('toggleFullscreen should toggle between states', () async {
      expect(controller.isFullscreen, false);
      
      await controller.toggleFullscreen();
      expect(controller.isFullscreen, true);
      
      await controller.toggleFullscreen();
      expect(controller.isFullscreen, false);
    });

    test('enterFullscreen when already fullscreen should not change state', () async {
      await controller.enterFullscreen();
      final firstState = controller.state;
      
      await controller.enterFullscreen();
      expect(controller.state, firstState);
    });

    test('exitFullscreen when already normal should not change state', () async {
      final initialState = controller.state;
      
      await controller.exitFullscreen();
      expect(controller.state, initialState);
    });

    test('stateStream should emit state changes', () async {
      final states = <FullscreenState>[];
      final subscription = controller.stateStream.listen(states.add);

      await controller.enterFullscreen();
      await controller.exitFullscreen();

      await Future.delayed(const Duration(milliseconds: 100));
      
      expect(states, [FullscreenState.fullscreen, FullscreenState.normal]);
      
      await subscription.cancel();
    });

    test('should support landscape orientation mode', () async {
      final config = FullscreenConfiguration(
        orientation: FullscreenOrientation.landscape,
      );
      final landscapeController = FullscreenController(config: config);

      await landscapeController.enterFullscreen();
      expect(landscapeController.isFullscreen, true);

      await landscapeController.dispose();
    });

    test('should support portrait orientation mode', () async {
      final config = FullscreenConfiguration(
        orientation: FullscreenOrientation.portrait,
      );
      final portraitController = FullscreenController(config: config);

      await portraitController.enterFullscreen();
      expect(portraitController.isFullscreen, true);

      await portraitController.dispose();
    });

    test('should support both orientations mode', () async {
      final config = FullscreenConfiguration(
        orientation: FullscreenOrientation.both,
      );
      final bothController = FullscreenController(config: config);

      await bothController.enterFullscreen();
      expect(bothController.isFullscreen, true);

      await bothController.dispose();
    });

    test('handleOrientationChange should update current orientation', () {
      controller.handleOrientationChange(DeviceOrientation.landscapeLeft);
      expect(controller.currentOrientation, DeviceOrientation.landscapeLeft);

      controller.handleOrientationChange(DeviceOrientation.portraitUp);
      expect(controller.currentOrientation, DeviceOrientation.portraitUp);
    });

    test('orientationStream should emit orientation changes', () async {
      final orientations = <DeviceOrientation>[];
      final subscription = controller.orientationStream.listen(orientations.add);

      controller.handleOrientationChange(DeviceOrientation.landscapeLeft);
      controller.handleOrientationChange(DeviceOrientation.portraitUp);

      await Future.delayed(const Duration(milliseconds: 100));
      
      expect(orientations, [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.portraitUp,
      ]);
      
      await subscription.cancel();
    });

    test('setPlayerState should preserve player state', () {
      controller.setPlayerState(wasPlaying: true);
      expect(controller.wasPlaying, true);

      controller.setPlayerState(wasPlaying: false);
      expect(controller.wasPlaying, false);
    });

    test('updateConfig should update configuration', () {
      final newConfig = FullscreenConfiguration(
        orientation: FullscreenOrientation.portrait,
        hideSystemUI: false,
      );

      controller.updateConfig(newConfig);
      expect(controller.config.orientation, FullscreenOrientation.portrait);
      expect(controller.config.hideSystemUI, false);
    });

    test('dispose should exit fullscreen if active', () async {
      await controller.enterFullscreen();
      expect(controller.isFullscreen, true);

      await controller.dispose();
      // After dispose, the controller should have exited fullscreen
      // Note: We can't check state after dispose as streams are closed
    });

    test('enterFullscreen with custom orientation should use provided orientation', () async {
      await controller.enterFullscreen(
        orientation: FullscreenOrientation.portrait,
      );
      expect(controller.isFullscreen, true);
    });

    test('enterFullscreen with hideSystemUI false should not hide UI', () async {
      await controller.enterFullscreen(hideSystemUI: false);
      expect(controller.isFullscreen, true);
    });

    test('exitFullscreen with restoreOrientation false should not restore', () async {
      await controller.enterFullscreen();
      await controller.exitFullscreen(restoreOrientation: false);
      expect(controller.isFullscreen, false);
    });

    test('exitFullscreen with showSystemUI false should not show UI', () async {
      await controller.enterFullscreen();
      await controller.exitFullscreen(showSystemUI: false);
      expect(controller.isFullscreen, false);
    });
  });
}
