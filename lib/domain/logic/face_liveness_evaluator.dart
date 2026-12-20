/// Lightweight snapshot of a detected face used for deterministic liveness evaluation.
class DetectedFaceMetrics {
  const DetectedFaceMetrics({
    this.leftEyeOpenProbability,
    this.rightEyeOpenProbability,
    this.headEulerAngleY,
    this.headEulerAngleZ,
    this.boundingBoxWidthRatio,
  });

  final double? leftEyeOpenProbability;
  final double? rightEyeOpenProbability;
  final double? headEulerAngleY;
  final double? headEulerAngleZ;
  final double? boundingBoxWidthRatio;
}

enum LivenessStage {
  noFace,
  multipleFaces,
  faceNotAligned,
  faceTooFar,
  waitingForBlink,
  blinkClosing,
  verified,
}

class LivenessEvaluation {
  const LivenessEvaluation({
    required this.stage,
    required this.instruction,
    required this.isFaceValid,
    required this.isVerified,
  });

  final LivenessStage stage;
  final String instruction;
  final bool isFaceValid;
  final bool isVerified;
}

/// Evaluates real-time face detection frames to enforce:
/// 1. Exactly 1 face in frame
/// 2. Face reasonably centered/facing forward & close enough
/// 3. Natural blink sequence (eyes open -> eyes closed -> eyes open)
///    to prevent static photo spoofing.
class FaceLivenessEvaluator {
  static const double _openEyeThreshold = 0.60;
  static const double _closedEyeThreshold = 0.35;
  static const double _maxHeadYawDegrees = 22.0;
  static const double _maxHeadRollDegrees = 22.0;
  static const double _minFaceWidthRatio = 0.18;

  bool _sawEyesOpen = false;
  bool _sawEyesClosedAfterOpen = false;
  bool _verified = false;

  bool get isVerified => _verified;

  void reset() {
    _sawEyesOpen = false;
    _sawEyesClosedAfterOpen = false;
    _verified = false;
  }

  LivenessEvaluation evaluate(List<DetectedFaceMetrics> faces) {
    if (_verified) {
      return const LivenessEvaluation(
        stage: LivenessStage.verified,
        instruction: 'Verifikasi wajah berhasil! Mengambil foto...',
        isFaceValid: true,
        isVerified: true,
      );
    }

    if (faces.isEmpty) {
      _sawEyesOpen = false;
      _sawEyesClosedAfterOpen = false;
      return const LivenessEvaluation(
        stage: LivenessStage.noFace,
        instruction: 'Posisikan wajah Anda di dalam bingkai oval.',
        isFaceValid: false,
        isVerified: false,
      );
    }

    if (faces.length > 1) {
      _sawEyesOpen = false;
      _sawEyesClosedAfterOpen = false;
      return const LivenessEvaluation(
        stage: LivenessStage.multipleFaces,
        instruction:
            'Terdeteksi lebih dari 1 wajah. Pastikan hanya wajah Anda di kamera.',
        isFaceValid: false,
        isVerified: false,
      );
    }

    final face = faces.first;

    if (face.boundingBoxWidthRatio != null &&
        face.boundingBoxWidthRatio! < _minFaceWidthRatio) {
      return const LivenessEvaluation(
        stage: LivenessStage.faceTooFar,
        instruction: 'Dekatkan wajah Anda sedikit lagi ke kamera.',
        isFaceValid: false,
        isVerified: false,
      );
    }

    final yaw = face.headEulerAngleY?.abs() ?? 0;
    final roll = face.headEulerAngleZ?.abs() ?? 0;
    if (yaw > _maxHeadYawDegrees || roll > _maxHeadRollDegrees) {
      return const LivenessEvaluation(
        stage: LivenessStage.faceNotAligned,
        instruction: 'Hadapkan wajah lurus ke depan kamera.',
        isFaceValid: false,
        isVerified: false,
      );
    }

    final left = face.leftEyeOpenProbability;
    final right = face.rightEyeOpenProbability;
    if (left == null || right == null) {
      return const LivenessEvaluation(
        stage: LivenessStage.waitingForBlink,
        instruction:
            'Pastikan pencahayaan cukup, lalu berkedip sekali untuk verifikasi.',
        isFaceValid: true,
        isVerified: false,
      );
    }

    final bothOpen = left >= _openEyeThreshold && right >= _openEyeThreshold;
    final bothClosed =
        left <= _closedEyeThreshold && right <= _closedEyeThreshold;

    if (!_sawEyesOpen) {
      if (bothOpen) {
        _sawEyesOpen = true;
      }
      return const LivenessEvaluation(
        stage: LivenessStage.waitingForBlink,
        instruction: 'Wajah terdeteksi! Silakan berkedip sekali.',
        isFaceValid: true,
        isVerified: false,
      );
    }

    if (!_sawEyesClosedAfterOpen) {
      if (bothClosed) {
        _sawEyesClosedAfterOpen = true;
        return const LivenessEvaluation(
          stage: LivenessStage.blinkClosing,
          instruction: 'Bagus! Buka kembali mata Anda...',
          isFaceValid: true,
          isVerified: false,
        );
      }
      return const LivenessEvaluation(
        stage: LivenessStage.waitingForBlink,
        instruction: 'Wajah terdeteksi! Silakan berkedip sekali.',
        isFaceValid: true,
        isVerified: false,
      );
    }

    if (bothOpen) {
      _verified = true;
      return const LivenessEvaluation(
        stage: LivenessStage.verified,
        instruction: 'Verifikasi wajah berhasil! Mengambil foto...',
        isFaceValid: true,
        isVerified: true,
      );
    }

    return const LivenessEvaluation(
      stage: LivenessStage.blinkClosing,
      instruction: 'Buka kembali mata Anda untuk mengambil foto...',
      isFaceValid: true,
      isVerified: false,
    );
  }
}
