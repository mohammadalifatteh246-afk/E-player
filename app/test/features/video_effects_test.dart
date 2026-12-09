import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/video_effects/models/video_effects_config.dart';

void main() {
  group('VideoEffectsConfig Unit Tests (VLC Parity)', () {
    test('Default configuration is completely neutral', () {
      final config = VideoEffectsConfig();
      expect(config.masterEnabled, isTrue);
      expect(config.brightness, equals(0.0));
      expect(config.contrast, equals(0.0));
      expect(config.saturation, equals(0.0));
      expect(config.gamma, equals(0.0));
      expect(config.hue, equals(0.0));
      expect(config.sharpen, isFalse);
      expect(config.sharpenSigma, equals(0.5));
      expect(config.bandingRemoval, isFalse);
      expect(config.invert, isFalse);
      expect(config.sepia, isFalse);
      expect(config.colorThreshold, isFalse);
      expect(config.colorThresholdColor, equals(0xFF0000));
      expect(config.colorThresholdSimilarity, equals(0.30));
      expect(config.colorThresholdSaturation, equals(0.20));
      expect(config.flipHorizontal, isFalse);
      expect(config.flipVertical, isFalse);
      expect(config.rotationAngle, equals(0.0));
      expect(config.logoEnabled, isFalse);
      expect(config.logoPosition, equals(VideoOverlayPosition.topRight));
      expect(config.marqueeEnabled, isFalse);
      expect(config.marqueePosition, equals(VideoOverlayPosition.topLeft));
      expect(config.isNeutral, isTrue);
    });

    test('isNeutral correctly detects non-neutral mutations', () {
      final config = VideoEffectsConfig();
      expect(config.isNeutral, isTrue);

      config.contrast = 15.0;
      expect(config.isNeutral, isFalse);

      config.contrast = 0.0;
      expect(config.isNeutral, isTrue);

      config.sharpen = true;
      expect(config.isNeutral, isFalse);

      config.sharpen = false;
      config.colorThreshold = true;
      expect(config.isNeutral, isFalse);

      config.colorThreshold = false;
      config.marqueeEnabled = true;
      expect(config.isNeutral, isFalse);
    });

    test('resetEssential restores only adjust and sharpen values', () {
      final config = VideoEffectsConfig(
        contrast: 20.0,
        brightness: -10.0,
        saturation: 30.0,
        gamma: 5.0,
        hue: 45.0,
        sharpen: true,
        bandingRemoval: true,
        invert: true,
        flipHorizontal: true,
      );

      config.resetEssential();

      expect(config.contrast, equals(0.0));
      expect(config.brightness, equals(0.0));
      expect(config.saturation, equals(0.0));
      expect(config.gamma, equals(0.0));
      expect(config.hue, equals(0.0));
      expect(config.sharpen, isFalse);
      expect(config.bandingRemoval, isFalse);
      // Colors and geometry remain untouched
      expect(config.invert, isTrue);
      expect(config.flipHorizontal, isTrue);
    });

    test('resetColors restores only color effect filters', () {
      final config = VideoEffectsConfig(
        contrast: 25.0,
        invert: true,
        sepia: true,
        colorThreshold: true,
        colorThresholdColor: 0x00FF00,
        colorThresholdSimilarity: 0.50,
        colorThresholdSaturation: 0.40,
        flipVertical: true,
      );

      config.resetColors();

      expect(config.invert, isFalse);
      expect(config.sepia, isFalse);
      expect(config.colorThreshold, isFalse);
      expect(config.colorThresholdColor, equals(0xFF0000));
      expect(config.colorThresholdSimilarity, equals(0.30));
      expect(config.colorThresholdSaturation, equals(0.20));
      expect(config.contrast, equals(25.0));
      expect(config.flipVertical, isTrue);
    });

    test('resetGeometry restores only flip and continuous rotation', () {
      final config = VideoEffectsConfig(
        contrast: 10.0,
        flipHorizontal: true,
        flipVertical: true,
        rotationAngle: 180.0,
      );

      config.resetGeometry();

      expect(config.flipHorizontal, isFalse);
      expect(config.flipVertical, isFalse);
      expect(config.rotationAngle, equals(0.0));
      expect(config.contrast, equals(10.0));
    });

    test('resetOverlay restores only logo and marquee overlay settings', () {
      final config = VideoEffectsConfig(
        contrast: 15.0,
        logoEnabled: true,
        logoPath: '/path/to/logo.png',
        logoPosition: VideoOverlayPosition.bottomRight,
        marqueeEnabled: true,
        marqueeText: 'Custom Watermark',
      );

      config.resetOverlay();

      expect(config.logoEnabled, isFalse);
      expect(config.logoPath, isNull);
      expect(config.logoPosition, equals(VideoOverlayPosition.topRight));
      expect(config.marqueeEnabled, isFalse);
      expect(config.contrast, equals(15.0)); // Essential adjustment preserved
    });

    test('buildMpvVfString generates correct ffmpeg/mpv filter chains', () {
      final config = VideoEffectsConfig(
        sharpen: true,
        sharpenSigma: 0.75,
        bandingRemoval: true,
        bandingRadius: 20,
        flipHorizontal: true,
        flipVertical: true,
        invert: true,
        sepia: true,
        colorThreshold: true,
        colorThresholdColor: 0x00FF00,
        colorThresholdSimilarity: 0.35,
        colorThresholdSaturation: 0.20,
      );

      final vf = config.buildMpvVfString();

      expect(vf, contains('unsharp=lx=5:ly=5:la=0.75'));
      expect(vf, contains('gradfun=radius=20'));
      expect(vf, contains('hflip'));
      expect(vf, contains('vflip'));
      expect(vf, contains('negate'));
      expect(
        vf,
        contains('colorhold=color=0x00FF00:similarity=0.35:blend=0.05'),
      );
      expect(vf, contains('colorchannelmixer='));
    });

    test('buildMpvVfString returns empty string when master is disabled', () {
      final config = VideoEffectsConfig(
        masterEnabled: false,
        sharpen: true,
        invert: true,
      );

      expect(config.buildMpvVfString(), equals(''));
    });

    test('toColorFilterMatrix returns valid 20-element 4x5 matrix', () {
      final config = VideoEffectsConfig();
      final matrix = config.toColorFilterMatrix();

      expect(matrix.length, equals(20));
      // Neutral identity matrix diagonal: 1, 1, 1, 1
      expect(matrix[0], closeTo(1.0, 0.001));
      expect(matrix[6], closeTo(1.0, 0.001));
      expect(matrix[12], closeTo(1.0, 0.001));
      expect(matrix[18], closeTo(1.0, 0.001));
    });

    test('toColorFilterMatrix handles Invert Negate transformation', () {
      final config = VideoEffectsConfig(invert: true);
      final matrix = config.toColorFilterMatrix();

      expect(matrix[0], closeTo(-1.0, 0.001));
      expect(matrix[4], closeTo(255.0, 0.001)); // offset
      expect(matrix[6], closeTo(-1.0, 0.001));
      expect(matrix[9], closeTo(255.0, 0.001));
      expect(matrix[12], closeTo(-1.0, 0.001));
      expect(matrix[14], closeTo(255.0, 0.001));
    });

    test(
      'toColorFilterMatrix handles Color Threshold Selective Color preview',
      () {
        final config = VideoEffectsConfig(
          colorThreshold: true,
          colorThresholdColor: 0xFF0000,
          colorThresholdSimilarity: 0.30,
        );
        final matrix = config.toColorFilterMatrix();

        expect(matrix.length, equals(20));
        for (final val in matrix) {
          expect(val.isFinite, isTrue);
        }
      },
    );

    test('Presets produce expected creative grading values', () {
      final vibrant = VideoEffectsConfig.presetVibrant();
      expect(vibrant.contrast, equals(18.0));
      expect(vibrant.saturation, equals(28.0));

      final warm = VideoEffectsConfig.presetCinemaWarm();
      expect(warm.sepia, isTrue);
      expect(warm.sepiaIntensity, equals(0.15));

      final mono = VideoEffectsConfig.presetMonochromeNoir();
      expect(mono.saturation, equals(-100.0));
      expect(mono.contrast, equals(25.0));

      final night = VideoEffectsConfig.presetNightComfort();
      expect(night.brightness, equals(-15.0));

      final crisp = VideoEffectsConfig.presetCrispDetail();
      expect(crisp.sharpen, isTrue);
      expect(crisp.sharpenSigma, equals(0.85));
    });

    test('JSON serialization round-trip retains all parameters', () {
      final original = VideoEffectsConfig(
        brightness: 12.0,
        contrast: -8.0,
        saturation: 44.0,
        gamma: 3.0,
        hue: -25.0,
        sharpen: true,
        sharpenSigma: 1.25,
        bandingRemoval: true,
        bandingRadius: 24,
        invert: true,
        sepia: true,
        sepiaIntensity: 0.65,
        colorThreshold: true,
        colorThresholdColor: 0x00FF00,
        colorThresholdSimilarity: 0.42,
        colorThresholdSaturation: 0.18,
        flipHorizontal: true,
        flipVertical: false,
        rotationAngle: 45.0,
        logoEnabled: true,
        logoPath: 'C:/assets/watermark.png',
        logoPosition: VideoOverlayPosition.bottomRight,
        logoOpacity: 0.75,
        logoScale: 1.2,
        marqueeEnabled: true,
        marqueeText: '%t • %p / %l',
        marqueePosition: VideoOverlayPosition.topCenter,
        marqueeFontSize: 20.0,
        marqueeColor: 0x00FFCC,
        marqueeShowBackground: true,
      );

      final json = original.toJson();
      final restored = VideoEffectsConfig.fromJson(json);

      expect(restored.brightness, equals(12.0));
      expect(restored.contrast, equals(-8.0));
      expect(restored.saturation, equals(44.0));
      expect(restored.gamma, equals(3.0));
      expect(restored.hue, equals(-25.0));
      expect(restored.sharpen, isTrue);
      expect(restored.sharpenSigma, equals(1.25));
      expect(restored.bandingRemoval, isTrue);
      expect(restored.bandingRadius, equals(24));
      expect(restored.invert, isTrue);
      expect(restored.sepia, isTrue);
      expect(restored.sepiaIntensity, equals(0.65));
      expect(restored.colorThreshold, isTrue);
      expect(restored.colorThresholdColor, equals(0x00FF00));
      expect(restored.colorThresholdSimilarity, equals(0.42));
      expect(restored.colorThresholdSaturation, equals(0.18));
      expect(restored.flipHorizontal, isTrue);
      expect(restored.flipVertical, isFalse);
      expect(restored.rotationAngle, equals(45.0));
      expect(restored.logoEnabled, isTrue);
      expect(restored.logoPath, equals('C:/assets/watermark.png'));
      expect(restored.logoPosition, equals(VideoOverlayPosition.bottomRight));
      expect(restored.logoOpacity, equals(0.75));
      expect(restored.logoScale, equals(1.2));
      expect(restored.marqueeEnabled, isTrue);
      expect(restored.marqueeText, equals('%t • %p / %l'));
      expect(restored.marqueePosition, equals(VideoOverlayPosition.topCenter));
      expect(restored.marqueeFontSize, equals(20.0));
      expect(restored.marqueeColor, equals(0x00FFCC));
      expect(restored.marqueeShowBackground, isTrue);
    });
  });
}
