import 'package:absen_pkm/domain/logic/selfie_crop_helper.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  group('SelfieOvalGeometry', () {
    test('uses 70% width, 1.32 height ratio, and 45% vertical center on portrait',
        () {
      final geometry = SelfieOvalGeometry.fromViewport(const Size(400, 800));

      expect(geometry.ovalRect.width, closeTo(280.0, 0.01));
      expect(geometry.ovalRect.height, closeTo(280.0 * 1.32, 0.01));
      expect(geometry.ovalRect.center.dx, closeTo(200.0, 0.01));
      expect(geometry.ovalRect.center.dy, closeTo(360.0, 0.01));
    });

    test('caps oval height on short viewports while preserving 1.32 ratio', () {
      final geometry = SelfieOvalGeometry.fromViewport(const Size(500, 350));

      expect(geometry.ovalRect.height, closeTo(350 * 0.80, 0.01));
      expect(
        geometry.ovalRect.height / geometry.ovalRect.width,
        closeTo(1.32, 0.01),
      );
      expect(geometry.ovalRect.center.dx, closeTo(250.0, 0.01));
      expect(geometry.ovalRect.center.dy, closeTo(350 * 0.45, 0.01));
    });
  });

  group('computeDisplayedPreviewAspectRatio', () {
    test('inverts raw sensor aspect ratio on portrait mobile', () {
      final ratio = computeDisplayedPreviewAspectRatio(
        rawCameraAspectRatio: 4 / 3,
        applicableOrientation: DeviceOrientation.portraitUp,
        isWeb: false,
      );
      expect(ratio, closeTo(0.75, 0.001));
    });

    test('preserves raw aspect ratio on landscape web webcam', () {
      final ratio = computeDisplayedPreviewAspectRatio(
        rawCameraAspectRatio: 16 / 9,
        applicableOrientation: DeviceOrientation.landscapeLeft,
        isWeb: true,
      );
      expect(ratio, closeTo(16 / 9, 0.001));
    });
  });

  group('computeOvalCropRect', () {
    test('maps BoxFit.cover landscape webcam preview into portrait oval crop',
        () {
      final geometry = SelfieOvalGeometry.fromViewport(const Size(400, 800));
      final crop = computeOvalCropRect(
        geometry: geometry,
        displayedPreviewAspectRatio: 16 / 9,
        imageWidth: 1280,
        imageHeight: 720,
        mirrorHorizontally: false,
        paddingRatio: 0.0,
      );

      // On 400x800 viewport with 16:9 cover, drawn size is 1422.22 x 800.
      // Oval width 280 / 1422.22 * 1280 = 252 px; oval height 369.6 / 800 * 720 = 332.64 px.
      expect(crop.x, greaterThan(450));
      expect(crop.width, inInclusiveRange(248, 256));
      expect(crop.height, inInclusiveRange(330, 338));
      expect(crop.height, greaterThan(crop.width));
    });

    test('reconciles preview vs capture aspect ratio mismatch', () {
      final geometry = SelfieOvalGeometry.fromViewport(const Size(360, 720));
      final crop = computeOvalCropRect(
        geometry: geometry,
        displayedPreviewAspectRatio: 3 / 4,
        imageWidth: 1080,
        imageHeight: 1920,
        mirrorHorizontally: true,
      );

      expect(crop.x, greaterThanOrEqualTo(0));
      expect(crop.y, greaterThanOrEqualTo(0));
      expect(crop.x + crop.width, lessThanOrEqualTo(1080));
      expect(crop.y + crop.height, lessThanOrEqualTo(1920));
      expect(crop.height, greaterThan(crop.width));
    });
  });

  group('cropSelfieToOvalJpeg', () {
    Uint8List makeSyntheticJpeg(int width, int height) {
      final image = img.Image(width: width, height: height);
      img.fill(image, color: img.ColorRgb8(30, 90, 140));
      // Draw a distinct bright rectangle at the center to represent a face.
      img.fillRect(
        image,
        x1: (width * 0.35).round(),
        y1: (height * 0.25).round(),
        x2: (width * 0.65).round(),
        y2: (height * 0.65).round(),
        color: img.ColorRgb8(230, 190, 160),
      );
      return Uint8List.fromList(img.encodeJpg(image, quality: 90));
    }

    test('crops upright portrait mobile photo to oval composition <= 2 MB', () {
      final raw = makeSyntheticJpeg(960, 1280);
      final croppedBytes = cropSelfieToOvalJpeg(
        SelfieCropParams(
          rawBytes: raw,
          viewportWidth: 390,
          viewportHeight: 760,
          displayedPreviewAspectRatio: 3 / 4,
          sensorOrientation: 270,
          isPortraitCapture: true,
          isFrontCamera: true,
          isWeb: false,
        ),
      );

      final decoded = img.decodeImage(croppedBytes);
      expect(decoded, isNotNull);
      expect(decoded!.height, greaterThan(decoded.width));
      expect(decoded.width, lessThan(960));
      expect(decoded.height, lessThan(1280));
      expect(croppedBytes.length, lessThanOrEqualTo(2 * 1024 * 1024));
    });

    test('rotates un-EXIF landscape mobile sensor image before cropping', () {
      final rawLandscape = makeSyntheticJpeg(1280, 960);
      final croppedBytes = cropSelfieToOvalJpeg(
        SelfieCropParams(
          rawBytes: rawLandscape,
          viewportWidth: 390,
          viewportHeight: 760,
          displayedPreviewAspectRatio: 3 / 4,
          sensorOrientation: 270,
          isPortraitCapture: true,
          isFrontCamera: true,
          isWeb: false,
        ),
      );

      final decoded = img.decodeImage(croppedBytes);
      expect(decoded, isNotNull);
      expect(decoded!.height, greaterThan(decoded.width));
      expect(croppedBytes.length, lessThanOrEqualTo(2 * 1024 * 1024));
    });

    test('crops landscape web webcam photo to portrait oval composition', () {
      final rawWeb = makeSyntheticJpeg(1280, 720);
      final croppedBytes = cropSelfieToOvalJpeg(
        SelfieCropParams(
          rawBytes: rawWeb,
          viewportWidth: 520,
          viewportHeight: 800,
          displayedPreviewAspectRatio: 16 / 9,
          sensorOrientation: 0,
          isPortraitCapture: false,
          isFrontCamera: true,
          isWeb: true,
        ),
      );

      final decoded = img.decodeImage(croppedBytes);
      expect(decoded, isNotNull);
      expect(decoded!.height, greaterThan(decoded.width));
      expect(decoded.width, lessThan(1280));
      expect(croppedBytes.length, lessThanOrEqualTo(2 * 1024 * 1024));
    });
  });
}
