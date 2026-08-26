import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yopap/app.dart';
import 'package:yopap/core/ai/frame_analyzer.dart';
import 'package:yopap/core/ai/photo_analyzer.dart';
import 'package:yopap/core/ai/pose_detector.dart';
import 'package:yopap/core/guidance/photography_guidance.dart';

void main() {
  group('YoPAP MVP v1.0 — Comprehensive Test Suite', () {
    testWidgets('App starts on Splash and shows brand name', (tester) async {
      await tester.pumpWidget(const YoPAPApp());
      await tester.pump();

      expect(find.text('YoPAP'), findsWidgets);
      expect(find.text('Your Personal AI Photographer'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 3000));
      await tester.pumpAndSettle();
    });

    testWidgets('Splash shows LinearProgressIndicator', (tester) async {
      await tester.pumpWidget(const YoPAPApp());
      await tester.pump();

      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 3000));
      await tester.pumpAndSettle();
    });

    test('AppRoutes constants are defined for all 7 screens', () {
      expect(AppRoutes.splash, '/');
      expect(AppRoutes.permission, '/permission');
      expect(AppRoutes.home, '/home');
      expect(AppRoutes.styleSelection, '/style-selection');
      expect(AppRoutes.camera, '/camera');
      expect(AppRoutes.photoReview, '/photo-review');
      expect(AppRoutes.settings, '/settings');
    });

    test('PhotoAnalysisResult score and factor breakdowns remain within 0-100 bounds', () {
      final fallback = PhotoAnalysisResult.fallback(style: 'Portrait');

      expect(fallback.overallScore, greaterThanOrEqualTo(0));
      expect(fallback.overallScore, lessThanOrEqualTo(100));
      expect(fallback.verdict, PhotoVerdict.greatShot);
      expect(fallback.verdictTitle, 'Great Shot!');
      expect(fallback.factors.lightingScore, greaterThanOrEqualTo(0));
      expect(fallback.factors.lightingScore, lessThanOrEqualTo(100));
      expect(fallback.factors.compositionScore, greaterThanOrEqualTo(0));
      expect(fallback.factors.compositionScore, lessThanOrEqualTo(100));
      expect(fallback.suggestions.isNotEmpty, isTrue);
    });

    test('OnDevicePhotoAnalyzer returns safe analysis for missing files', () async {
      final result = await OnDevicePhotoAnalyzer.analyzePhoto(
        filePath: 'non_existent_path.jpg',
        style: 'Cinematic',
      );

      expect(result.overallScore, greaterThanOrEqualTo(0));
      expect(result.overallScore, lessThanOrEqualTo(100));
      expect(result.verdictTitle, isNotEmpty);
      expect(result.suggestions.length, greaterThanOrEqualTo(2));
    });

    test('Person detected state produces pose guidance and readiness', () {
      const person = HumanSubject(
        isPersonDetected: true,
        confidence: 0.85,
        landmarks: HumanPoseLandmarks(
          head: Offset(0.5, 0.25),
          shoulderLeft: Offset(0.3, 0.4),
          shoulderRight: Offset(0.7, 0.4),
        ),
      );

      final frame = FrameAnalysisResult(
        luminance: 120.0,
        lightingCondition: LightingCondition.good,
        isSubjectDetected: true,
        horizontalPosition: SubjectHorizontalPosition.center,
        verticalPosition: SubjectVerticalPosition.middle,
        distance: SubjectDistance.optimal,
        personSubject: person,
        analysisTimestamp: DateTime.now(),
      );

      final guidance = PhotographyGuidanceEngine.evaluateFrame(
        frame: frame,
        style: 'Portrait',
      );

      expect(guidance.personSubject.isPersonDetected, isTrue);
      expect(guidance.compositionStatus, 'Good Portrait Pose');
      expect(guidance.readiness, ReadinessState.ready);
    });

    test('Tilted shoulder posture detection suggests relaxing shoulders', () {
      const tiltedPerson = HumanSubject(
        isPersonDetected: true,
        confidence: 0.85,
        landmarks: HumanPoseLandmarks(
          head: Offset(0.5, 0.25),
          shoulderLeft: Offset(0.3, 0.30),
          shoulderRight: Offset(0.7, 0.50), // Significant tilt
        ),
      );

      final frame = FrameAnalysisResult(
        luminance: 120.0,
        lightingCondition: LightingCondition.good,
        isSubjectDetected: true,
        horizontalPosition: SubjectHorizontalPosition.center,
        verticalPosition: SubjectVerticalPosition.middle,
        distance: SubjectDistance.optimal,
        personSubject: tiltedPerson,
        analysisTimestamp: DateTime.now(),
      );

      final guidance = PhotographyGuidanceEngine.evaluateFrame(
        frame: frame,
        style: 'Portrait',
      );

      expect(guidance.voiceInstruction, contains('Relax your shoulders'));
      expect(guidance.readiness, ReadinessState.adjusting);
    });

    test('No-person state gracefully handles Landscape mode fallback', () {
      final frame = FrameAnalysisResult(
        luminance: 120.0,
        lightingCondition: LightingCondition.good,
        isSubjectDetected: false,
        horizontalPosition: SubjectHorizontalPosition.none,
        verticalPosition: SubjectVerticalPosition.none,
        distance: SubjectDistance.unknown,
        personSubject: HumanSubject.none(),
        analysisTimestamp: DateTime.now(),
      );

      final guidance = PhotographyGuidanceEngine.evaluateFrame(
        frame: frame,
        style: 'Landscape',
      );

      expect(guidance.personSubject.isPersonDetected, isFalse);
      expect(guidance.compositionStatus, 'Landscape: Horizon Level');
      expect(guidance.readiness, ReadinessState.ready);
    });
  });
}
