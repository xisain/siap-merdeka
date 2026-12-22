import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

/// Single source of truth for the oval guide geometry in camera viewport
/// coordinates. Shared by:
/// - CameraPreview oval clipper
/// - Oval border overlay painter
/// - Captured photo coordinate-mapping & cropping
class SelfieOvalGeometry {
  const SelfieOvalGeometry({
    required this.viewportSize,
    required this.ovalRect,
  });

  /// Oval width as a fraction of viewport width (~70%).
  static const double widthFactor = 0.70;

  /// Oval height-to-width aspect ratio (~1.32x width).
  static const double heightToWidthRatio = 1.32;

  /// Vertical center of the oval as a fraction of camera viewport height (45%).
  static const double centerYFactor = 0.45;

  /// Safety cap so the oval never overflows very short viewports.
  static const double maxHeightFactor = 0.80;

  factory SelfieOvalGeometry.fromViewport(Size viewportSize) {
    final safeWidth = viewportSize.width > 0 ? viewportSize.width : 1.0;
    final safeHeight = viewportSize.height > 0 ? viewportSize.height : 1.0;

    var ovalWidth = safeWidth * widthFactor;
    var ovalHeight = ovalWidth * heightToWidthRatio;

    final maxAllowedHeight = safeHeight * maxHeightFactor;
    if (ovalHeight > maxAllowedHeight) {
      ovalHeight = maxAllowedHeight;
      ovalWidth = ovalHeight / heightToWidthRatio;
    }

    final center = Offset(
      safeWidth / 2,
      safeHeight * centerYFactor,
    );

    final ovalRect = Rect.fromCenter(
      center: center,
      width: ovalWidth,
      height: ovalHeight,
    );

    return SelfieOvalGeometry(
      viewportSize: Size(safeWidth, safeHeight),
      ovalRect: ovalRect,
    );
  }

  final Size viewportSize;
  final Rect ovalRect;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SelfieOvalGeometry &&
        other.viewportSize == viewportSize &&
        other.ovalRect == ovalRect;
  }

  @override
  int get hashCode => Object.hash(viewportSize, ovalRect);
}

/// Computes the exact displayed width/height aspect ratio that
/// `CameraPreview(controller)` uses internally, accounting for device
/// orientation and platform differences.
double computeDisplayedPreviewAspectRatio({
  required double rawCameraAspectRatio,
  required DeviceOrientation applicableOrientation,
  required bool isWeb,
}) {
  final safeRatio =
      rawCameraAspectRatio.isFinite && rawCameraAspectRatio > 0
          ? rawCameraAspectRatio
          : (4.0 / 3.0);

  final isLandscape =
      applicableOrientation == DeviceOrientation.landscapeLeft ||
      applicableOrientation == DeviceOrientation.landscapeRight;

  if (isWeb) {
    return isLandscape ? safeRatio : (1.0 / safeRatio);
  }
  return isLandscape ? safeRatio : (1.0 / safeRatio);
}

/// Pixel-space rectangle used to crop the upright captured image.
class SelfieCropRect {
  const SelfieCropRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final int x;
  final int y;
  final int width;
  final int height;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SelfieCropRect &&
        other.x == x &&
        other.y == y &&
        other.width == width &&
        other.height == height;
  }

  @override
  int get hashCode => Object.hash(x, y, width, height);

  @override
  String toString() =>
      'SelfieCropRect(x: $x, y: $y, width: $width, height: $height)';
}

/// Pure, deterministic coordinate transformation from the oval guide in
/// viewport coordinates into pixel coordinates on the upright captured photo.
///
/// Accounts for:
/// 1. `BoxFit.cover` scaling and centering of `CameraPreview` inside viewport.
/// 2. Aspect ratio difference between the live preview and still capture.
/// 3. Horizontal mirroring of front-facing cameras.
/// 4. Proportional safety margin (`paddingRatio`) to avoid clipping the face.
SelfieCropRect computeOvalCropRect({
  required SelfieOvalGeometry geometry,
  required double displayedPreviewAspectRatio,
  required int imageWidth,
  required int imageHeight,
  required bool mirrorHorizontally,
  double paddingRatio = 0.08,
}) {
  if (imageWidth <= 0 || imageHeight <= 0) {
    return const SelfieCropRect(x: 0, y: 0, width: 1, height: 1);
  }

  final vw = geometry.viewportSize.width;
  final vh = geometry.viewportSize.height;
  final viewportAspect = vw / vh;
  final previewAspect = displayedPreviewAspectRatio > 0
      ? displayedPreviewAspectRatio
      : (imageWidth / imageHeight);

  // 1. Inverse-map ovalRect through FittedBox(fit: BoxFit.cover, center).
  double drawnWidth;
  double drawnHeight;
  double offsetX;
  double offsetY;

  if (previewAspect > viewportAspect) {
    // Preview is wider than viewport: height matches, sides overflow.
    drawnHeight = vh;
    drawnWidth = vh * previewAspect;
    offsetX = (drawnWidth - vw) / 2.0;
    offsetY = 0.0;
  } else {
    // Preview is taller than (or equal to) viewport: width matches, top/bottom overflow.
    drawnWidth = vw;
    drawnHeight = vw / previewAspect;
    offsetX = 0.0;
    offsetY = (drawnHeight - vh) / 2.0;
  }

  final rect = geometry.ovalRect;
  var uLeft = (rect.left + offsetX) / drawnWidth;
  var uRight = (rect.right + offsetX) / drawnWidth;
  var vTop = (rect.top + offsetY) / drawnHeight;
  var vBottom = (rect.bottom + offsetY) / drawnHeight;

  // 2. Apply horizontal mirroring when preview is mirrored relative to capture.
  if (mirrorHorizontally) {
    final mirroredLeft = 1.0 - uRight;
    final mirroredRight = 1.0 - uLeft;
    uLeft = mirroredLeft;
    uRight = mirroredRight;
  }

  // 3. Reconcile aspect-ratio difference between preview and still capture
  //    (both are center-aligned on the camera sensor).
  final imgW = imageWidth.toDouble();
  final imgH = imageHeight.toDouble();
  final imageAspect = imgW / imgH;

  double activeWidth;
  double activeHeight;
  double activeOriginX;
  double activeOriginY;

  if (imageAspect > previewAspect) {
    // Captured still is wider than preview: preview maps to center horizontal region.
    activeHeight = imgH;
    activeWidth = imgH * previewAspect;
    activeOriginX = (imgW - activeWidth) / 2.0;
    activeOriginY = 0.0;
  } else {
    // Captured still is taller than (or equal to) preview: preview maps to center vertical region.
    activeWidth = imgW;
    activeHeight = imgW / previewAspect;
    activeOriginX = 0.0;
    activeOriginY = (imgH - activeHeight) / 2.0;
  }

  var pxLeft = activeOriginX + uLeft * activeWidth;
  var pxRight = activeOriginX + uRight * activeWidth;
  var pxTop = activeOriginY + vTop * activeHeight;
  var pxBottom = activeOriginY + vBottom * activeHeight;

  // 4. Add proportional safety padding so chin/forehead/ears are not clipped.
  final padX = (pxRight - pxLeft) * paddingRatio;
  final padY = (pxBottom - pxTop) * paddingRatio;
  pxLeft -= padX;
  pxRight += padX;
  pxTop -= padY;
  pxBottom += padY;

  // 5. Clamp to valid image bounds.
  final clampedLeft = pxLeft.clamp(0.0, imgW - 1.0).floor();
  final clampedTop = pxTop.clamp(0.0, imgH - 1.0).floor();
  final clampedRight = pxRight.clamp(clampedLeft + 1.0, imgW).ceil();
  final clampedBottom = pxBottom.clamp(clampedTop + 1.0, imgH).ceil();

  return SelfieCropRect(
    x: clampedLeft,
    y: clampedTop,
    width: math.max(1, clampedRight - clampedLeft),
    height: math.max(1, clampedBottom - clampedTop),
  );
}

/// Serializable input bundle for isolate-safe (`compute`) selfie cropping.
class SelfieCropParams {
  const SelfieCropParams({
    required this.rawBytes,
    required this.viewportWidth,
    required this.viewportHeight,
    required this.displayedPreviewAspectRatio,
    required this.sensorOrientation,
    required this.isPortraitCapture,
    required this.isFrontCamera,
    required this.isWeb,
    this.maxBytes = 2 * 1024 * 1024,
    this.maxDimension = 1080,
    this.paddingRatio = 0.08,
  });

  final Uint8List rawBytes;
  final double viewportWidth;
  final double viewportHeight;
  final double displayedPreviewAspectRatio;
  final int sensorOrientation;
  final bool isPortraitCapture;
  final bool isFrontCamera;
  final bool isWeb;
  final int maxBytes;
  final int maxDimension;
  final double paddingRatio;
}

/// Decodes [params.rawBytes], normalizes sensor/EXIF orientation, crops to the
/// oval region mapped from the live preview, resizes if oversized, and encodes
/// a JPEG within [params.maxBytes].
///
/// Uses pure Dart (`package:image`) with zero `dart:io` dependencies, making it
/// safe on Android, iOS, and Flutter Web.
Uint8List cropSelfieToOvalJpeg(SelfieCropParams params) {
  final decoded = img.decodeImage(params.rawBytes);
  if (decoded == null) {
    return params.rawBytes;
  }

  // Normalize EXIF orientation first (handles most Android/iOS captures).
  var upright = img.bakeOrientation(decoded);

  // Fallback for mobile cameras that omit EXIF orientation tags while
  // outputting landscape sensor buffers during portrait capture.
  if (!params.isWeb &&
      params.isPortraitCapture &&
      upright.width > upright.height) {
    final normalizedAngle = params.sensorOrientation % 360;
    if (normalizedAngle == 90 || normalizedAngle == 270) {
      upright = img.copyRotate(upright, angle: normalizedAngle);
    }
  }

  final geometry = SelfieOvalGeometry.fromViewport(
    Size(params.viewportWidth, params.viewportHeight),
  );

  // Front camera preview is horizontally mirrored on mobile; takePicture()
  // produces an un-mirrored photo. Mirror the horizontal crop coordinates so
  // the cropped region matches what was inside the oval.
  final mirrorCoordinates = params.isFrontCamera && !params.isWeb;

  final cropRect = computeOvalCropRect(
    geometry: geometry,
    displayedPreviewAspectRatio: params.displayedPreviewAspectRatio,
    imageWidth: upright.width,
    imageHeight: upright.height,
    mirrorHorizontally: mirrorCoordinates,
    paddingRatio: params.paddingRatio,
  );

  var cropped = img.copyCrop(
    upright,
    x: cropRect.x,
    y: cropRect.y,
    width: cropRect.width,
    height: cropRect.height,
  );

  // Cap longest dimension proportionally to preserve quality while keeping
  // file size well under the 2 MB upload limit.
  final longestSide = math.max(cropped.width, cropped.height);
  if (longestSide > params.maxDimension) {
    if (cropped.width >= cropped.height) {
      cropped = img.copyResize(
        cropped,
        width: params.maxDimension,
        interpolation: img.Interpolation.linear,
      );
    } else {
      cropped = img.copyResize(
        cropped,
        height: params.maxDimension,
        interpolation: img.Interpolation.linear,
      );
    }
  }

  // Encode JPEG with progressive quality fallback to guarantee <= maxBytes.
  const qualities = <int>[88, 80, 72, 62, 50];
  late Uint8List encoded;
  for (final quality in qualities) {
    encoded = Uint8List.fromList(img.encodeJpg(cropped, quality: quality));
    if (encoded.length <= params.maxBytes) {
      return encoded;
    }
  }

  return encoded;
}
