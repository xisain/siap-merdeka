import 'package:absen_pkm/domain/logic/face_liveness_evaluator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FaceLivenessEvaluator', () {
    test('rejects empty frame and multiple faces', () {
      final evaluator = FaceLivenessEvaluator();

      final noFace = evaluator.evaluate(const []);
      expect(noFace.stage, LivenessStage.noFace);
      expect(noFace.isVerified, isFalse);

      final multi = evaluator.evaluate(const [
        DetectedFaceMetrics(
          leftEyeOpenProbability: 0.9,
          rightEyeOpenProbability: 0.9,
        ),
        DetectedFaceMetrics(
          leftEyeOpenProbability: 0.9,
          rightEyeOpenProbability: 0.9,
        ),
      ]);
      expect(multi.stage, LivenessStage.multipleFaces);
      expect(multi.isVerified, isFalse);
    });

    test('rejects face that is too far or turned away', () {
      final evaluator = FaceLivenessEvaluator();

      final tooFar = evaluator.evaluate(const [
        DetectedFaceMetrics(
          boundingBoxWidthRatio: 0.10,
          leftEyeOpenProbability: 0.9,
          rightEyeOpenProbability: 0.9,
        ),
      ]);
      expect(tooFar.stage, LivenessStage.faceTooFar);

      final turned = evaluator.evaluate(const [
        DetectedFaceMetrics(
          boundingBoxWidthRatio: 0.40,
          headEulerAngleY: 35.0,
          leftEyeOpenProbability: 0.9,
          rightEyeOpenProbability: 0.9,
        ),
      ]);
      expect(turned.stage, LivenessStage.faceNotAligned);
    });

    test('does not verify on static open-eyes photo', () {
      final evaluator = FaceLivenessEvaluator();

      for (var i = 0; i < 10; i++) {
        final result = evaluator.evaluate(const [
          DetectedFaceMetrics(
            boundingBoxWidthRatio: 0.40,
            headEulerAngleY: 2.0,
            headEulerAngleZ: 1.0,
            leftEyeOpenProbability: 0.95,
            rightEyeOpenProbability: 0.92,
          ),
        ]);
        expect(result.stage, LivenessStage.waitingForBlink);
        expect(result.isVerified, isFalse);
      }
    });

    test('verifies on natural blink sequence: open -> closed -> open', () {
      final evaluator = FaceLivenessEvaluator();

      final step1 = evaluator.evaluate(const [
        DetectedFaceMetrics(
          boundingBoxWidthRatio: 0.40,
          headEulerAngleY: 0,
          headEulerAngleZ: 0,
          leftEyeOpenProbability: 0.9,
          rightEyeOpenProbability: 0.9,
        ),
      ]);
      expect(step1.stage, LivenessStage.waitingForBlink);
      expect(step1.isVerified, isFalse);

      final step2 = evaluator.evaluate(const [
        DetectedFaceMetrics(
          boundingBoxWidthRatio: 0.40,
          headEulerAngleY: 0,
          headEulerAngleZ: 0,
          leftEyeOpenProbability: 0.1,
          rightEyeOpenProbability: 0.15,
        ),
      ]);
      expect(step2.stage, LivenessStage.blinkClosing);
      expect(step2.isVerified, isFalse);

      final step3 = evaluator.evaluate(const [
        DetectedFaceMetrics(
          boundingBoxWidthRatio: 0.40,
          headEulerAngleY: 0,
          headEulerAngleZ: 0,
          leftEyeOpenProbability: 0.85,
          rightEyeOpenProbability: 0.88,
        ),
      ]);
      expect(step3.stage, LivenessStage.verified);
      expect(step3.isVerified, isTrue);

      evaluator.reset();
      expect(evaluator.isVerified, isFalse);
    });
  });
}
