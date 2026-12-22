import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../data/services/camera_selfie_service.dart';
import '../../../../domain/logic/face_liveness_evaluator.dart';
import '../../../../domain/logic/selfie_crop_helper.dart';
import '../../../core/theme/app_theme.dart';

class LiveSelfieCameraScreen extends StatefulWidget {
  const LiveSelfieCameraScreen({super.key});

  @override
  State<LiveSelfieCameraScreen> createState() => _LiveSelfieCameraScreenState();
}

class _LiveSelfieCameraScreenState extends State<LiveSelfieCameraScreen> {
  static const int _maxBytes = 2 * 1024 * 1024; // 2 MB

  CameraController? _controller;
  CameraDescription? _frontCamera;
  FaceDetector? _faceDetector;
  final FaceLivenessEvaluator _evaluator = FaceLivenessEvaluator();

  bool _isInitializing = true;
  bool _isProcessingFrame = false;
  bool _isCapturing = false;
  String? _cameraError;
  Size? _cameraViewportSize;

  LivenessEvaluation _evaluation = const LivenessEvaluation(
    stage: LivenessStage.noFace,
    instruction: kIsWeb
        ? 'Posisikan wajah Anda di dalam bingkai oval, lalu tekan tombol Ambil Foto.'
        : 'Posisikan wajah Anda di dalam bingkai oval.',
    isFaceValid: kIsWeb,
    isVerified: false,
  );

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      _faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          enableClassification: true,
          enableTracking: true,
          minFaceSize: 0.15,
          performanceMode: FaceDetectorMode.fast,
        ),
      );
    }
    _initCamera();
  }

  @override
  void dispose() {
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      if (!kIsWeb && controller.value.isStreamingImages) {
        controller.stopImageStream().catchError((_) {});
      }
      controller.dispose();
    }
    _faceDetector?.close();
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isInitializing = false;
          _cameraError = 'Kamera tidak ditemukan pada perangkat ini.';
        });
        return;
      }

      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      _frontCamera = front;

      final controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: kIsWeb
            ? null
            : (Platform.isAndroid
                ? ImageFormatGroup.nv21
                : ImageFormatGroup.bgra8888),
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      _controller = controller;
      setState(() => _isInitializing = false);
      if (!kIsWeb) {
        await controller.startImageStream(_onCameraImage);
      }
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _cameraError = e.code == 'CameraAccessDenied'
            ? 'Izin kamera ditolak. Aktifkan izin kamera di Pengaturan Aplikasi.'
            : 'Gagal menginisialisasi kamera depan (${e.description ?? e.code}).';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _cameraError =
            'Tidak dapat membuka kamera depan. Pastikan izin kamera sudah aktif.';
      });
    }
  }

  Future<void> _onCameraImage(CameraImage image) async {
    if (_isProcessingFrame || _isCapturing || !mounted) return;
    _isProcessingFrame = true;

    try {
      final inputImage = _toInputImage(image);
      if (inputImage == null) return;

      final detector = _faceDetector;
      if (detector == null) return;
      final faces = await detector.processImage(inputImage);
      if (!mounted) return;

      final imageWidth = image.width > 0 ? image.width.toDouble() : 1.0;
      final metrics = faces
          .map(
            (face) => DetectedFaceMetrics(
              leftEyeOpenProbability: face.leftEyeOpenProbability,
              rightEyeOpenProbability: face.rightEyeOpenProbability,
              headEulerAngleY: face.headEulerAngleY,
              headEulerAngleZ: face.headEulerAngleZ,
              boundingBoxWidthRatio: face.boundingBox.width / imageWidth,
            ),
          )
          .toList();

      final result = _evaluator.evaluate(metrics);
      if (mounted) {
        setState(() => _evaluation = result);
      }

      if (result.isVerified && !_isCapturing) {
        await _captureAndReturn();
      }
    } catch (_) {
      // Ignore transient frame decode errors while streaming.
    } finally {
      _isProcessingFrame = false;
    }
  }

  DeviceOrientation _applicableOrientation(CameraController controller) {
    final value = controller.value;
    if (value.isRecordingVideo && value.recordingOrientation != null) {
      return value.recordingOrientation!;
    }
    return value.previewPauseOrientation ??
        value.lockedCaptureOrientation ??
        value.deviceOrientation;
  }

  double _displayedPreviewAspectRatio(CameraController controller) {
    return computeDisplayedPreviewAspectRatio(
      rawCameraAspectRatio: controller.value.aspectRatio,
      applicableOrientation: _applicableOrientation(controller),
      isWeb: kIsWeb,
    );
  }

  Future<void> _captureAndReturn() async {
    final controller = _controller;
    if (controller == null || _isCapturing) return;

    final fallbackViewportSize = MediaQuery.sizeOf(context);
    setState(() => _isCapturing = true);
    try {
      if (!kIsWeb && controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }

      final rawFile = await controller.takePicture();
      final rawBytes = await rawFile.readAsBytes();

      final viewportSize = _cameraViewportSize ?? fallbackViewportSize;
      final orientation = _applicableOrientation(controller);
      final isPortraitCapture =
          orientation == DeviceOrientation.portraitUp ||
          orientation == DeviceOrientation.portraitDown;
      final displayedAspect = _displayedPreviewAspectRatio(controller);
      final frontCamera = _frontCamera;

      final cropParams = SelfieCropParams(
        rawBytes: rawBytes,
        viewportWidth: viewportSize.width,
        viewportHeight: viewportSize.height,
        displayedPreviewAspectRatio: displayedAspect,
        sensorOrientation: frontCamera?.sensorOrientation ?? 0,
        isPortraitCapture: isPortraitCapture,
        isFrontCamera:
            frontCamera == null ||
            frontCamera.lensDirection == CameraLensDirection.front,
        isWeb: kIsWeb,
        maxBytes: _maxBytes,
      );

      final croppedBytes = kIsWeb
          ? cropSelfieToOvalJpeg(cropParams)
          : await compute(cropSelfieToOvalJpeg, cropParams);

      if (kIsWeb) {
        if (croppedBytes.length > _maxBytes) {
          throw const SelfieException(
            'Ukuran foto selfie melebihi batas 2 MB. Silakan coba lagi.',
          );
        }

        if (!mounted) return;
        Navigator.of(context).pop(
          SelfieFileData(
            path: rawFile.path,
            fileName:
                'selfie_web_${DateTime.now().millisecondsSinceEpoch}.jpg',
            sizeBytes: croppedBytes.length,
            bytes: croppedBytes,
            isLivenessVerified: false,
          ),
        );
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final croppedPath =
          '${tempDir.path}${Platform.pathSeparator}selfie_crop_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final croppedFile = await File(croppedPath).writeAsBytes(
        croppedBytes,
        flush: true,
      );

      final compressed = await _compressImage(croppedFile.path);
      if (compressed.path != croppedFile.path) {
        croppedFile.delete().catchError((_) => croppedFile);
      }
      final sizeBytes = await compressed.length();

      if (sizeBytes > _maxBytes) {
        throw const SelfieException(
          'Ukuran foto selfie melebihi batas 2 MB. Silakan coba lagi.',
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(
        SelfieFileData(
          path: compressed.path,
          fileName:
              'selfie_liveness_${DateTime.now().millisecondsSinceEpoch}.jpg',
          sizeBytes: sizeBytes,
          isLivenessVerified: true,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _evaluator.reset();
      setState(() {
        _isCapturing = false;
        _cameraError = e is SelfieException
            ? e.message
            : 'Gagal mengambil foto selfie. Silakan coba lagi.';
      });
    }
  }

  Future<File> _compressImage(String sourcePath) async {
    final tempDir = await getTemporaryDirectory();
    final targetPath =
        '${tempDir.path}${Platform.pathSeparator}selfie_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final result = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      targetPath,
      quality: 80,
      minWidth: 1080,
      minHeight: 1080,
      format: CompressFormat.jpeg,
    );

    if (result != null) {
      return File(result.path);
    }
    return File(sourcePath);
  }

  InputImage? _toInputImage(CameraImage image) {
    final camera = _frontCamera;
    final controller = _controller;
    if (camera == null || controller == null) return null;

    final sensorOrientation = camera.sensorOrientation;
    InputImageRotation? rotation;

    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else if (Platform.isAndroid) {
      const orientations = <DeviceOrientation, int>{
        DeviceOrientation.portraitUp: 0,
        DeviceOrientation.landscapeLeft: 90,
        DeviceOrientation.portraitDown: 180,
        DeviceOrientation.landscapeRight: 270,
      };
      final rotationCompensation =
          orientations[controller.value.deviceOrientation] ?? 0;
      final compensated = camera.lensDirection == CameraLensDirection.front
          ? (sensorOrientation + rotationCompensation) % 360
          : (sensorOrientation - rotationCompensation + 360) % 360;
      rotation = InputImageRotationValue.fromRawValue(compensated);
    }
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw as int);
    if (format == null) return null;

    if (Platform.isAndroid && format != InputImageFormat.nv21) {
      return null;
    }
    if (Platform.isIOS && format != InputImageFormat.bgra8888) {
      return null;
    }
    if (image.planes.length != 1) return null;

    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Color _overlayBorderColor() {
    switch (_evaluation.stage) {
      case LivenessStage.verified:
        return const Color(0xFF10B981);
      case LivenessStage.waitingForBlink:
      case LivenessStage.blinkClosing:
        return const Color(0xFF14B8A6);
      case LivenessStage.faceTooFar:
      case LivenessStage.faceNotAligned:
        return const Color(0xFFF59E0B);
      case LivenessStage.noFace:
      case LivenessStage.multipleFaces:
        return Colors.white70;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text(
          kIsWeb ? 'Ambil Foto Selfie' : 'Verifikasi Wajah (Liveness)',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: _isInitializing
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 12),
                  Text(
                    'Menyiapkan kamera depan...',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            )
          : _cameraError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.videocam_off_rounded,
                          color: AppTheme.warningColor,
                          size: 48,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _cameraError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Kembali'),
                        ),
                      ],
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final viewportSize = Size(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    _cameraViewportSize = viewportSize;
                    final ovalGeometry = SelfieOvalGeometry.fromViewport(
                      viewportSize,
                    );

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        if (controller != null &&
                            controller.value.isInitialized)
                          _buildCameraPreview(
                            controller: controller,
                            viewportSize: viewportSize,
                          ),
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _FaceOvalOverlayPainter(
                              geometry: ovalGeometry,
                              borderColor: _overlayBorderColor(),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 20,
                          left: 20,
                          right: 20,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _overlayBorderColor()
                                    .withValues(alpha: 0.8),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _evaluation.isVerified
                                      ? Icons.verified_user_rounded
                                      : _evaluation.isFaceValid
                                          ? Icons.remove_red_eye_outlined
                                          : Icons.face_retouching_natural,
                                  color: _overlayBorderColor(),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _evaluation.instruction,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 20,
                          right: 20,
                          bottom: 28,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (kIsWeb)
                                SizedBox(
                                  width: 240,
                                  child: FilledButton.icon(
                                    onPressed: _isCapturing
                                        ? null
                                        : _captureAndReturn,
                                    icon: _isCapturing
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.camera_alt_rounded),
                                    label: Text(
                                      _isCapturing
                                          ? 'Mengambil Foto...'
                                          : 'Ambil Foto Selfie',
                                    ),
                                  ),
                                )
                              else ...[
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _StepDot(
                                      label: '1. Wajah',
                                      active: _evaluation.isFaceValid ||
                                          _evaluation.isVerified,
                                    ),
                                    const SizedBox(width: 8),
                                    _StepDot(
                                      label: '2. Berkedip',
                                      active: _evaluation.stage ==
                                              LivenessStage.blinkClosing ||
                                          _evaluation.isVerified,
                                    ),
                                    const SizedBox(width: 8),
                                    _StepDot(
                                      label: '3. Ambil Foto',
                                      active: _evaluation.isVerified ||
                                          _isCapturing,
                                    ),
                                  ],
                                ),
                                if (_isCapturing) ...[
                                  const SizedBox(height: 16),
                                  const CircularProgressIndicator(
                                    color: Color(0xFF10B981),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
    );
  }

  Widget _buildCameraPreview({
    required CameraController controller,
    required Size viewportSize,
  }) {
    final displayedAspect = _displayedPreviewAspectRatio(controller);
    const baseHeight = 1000.0;
    final previewBoxWidth = baseHeight * displayedAspect;

    return ClipRect(
      child: SizedBox(
        width: viewportSize.width,
        height: viewportSize.height,
        child: FittedBox(
          fit: BoxFit.cover,
          alignment: Alignment.center,
          child: SizedBox(
            width: previewBoxWidth,
            height: baseHeight,
            child: CameraPreview(controller),
          ),
        ),
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFF059669)
            : Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? const Color(0xFF34D399) : Colors.white30,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? Colors.white : Colors.white70,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FaceOvalOverlayPainter extends CustomPainter {
  const _FaceOvalOverlayPainter({
    required this.geometry,
    required this.borderColor,
  });

  final SelfieOvalGeometry geometry;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final ovalRect = geometry.ovalRect;

    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(ovalRect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );

    canvas.drawOval(
      ovalRect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
  }

  @override
  bool shouldRepaint(covariant _FaceOvalOverlayPainter oldDelegate) {
    return oldDelegate.borderColor != borderColor ||
        oldDelegate.geometry != geometry;
  }
}
