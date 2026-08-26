import 'package:flutter/material.dart';
import '../ai/frame_analyzer.dart';
import '../ai/pose_detector.dart';
import '../widgets/yopap_widgets.dart';

/// Readiness state for shutter capture.
enum ReadinessState {
  notReady,
  adjusting,
  ready,
}

/// Dynamic, style-aware guidance state result.
class GuidanceState {
  const GuidanceState({
    required this.voiceInstruction,
    required this.lightingStatus,
    required this.lightingLevel,
    required this.stabilityStatus,
    required this.stabilityLevel,
    required this.compositionStatus,
    required this.compositionLevel,
    required this.suggestedDirection,
    required this.readiness,
    required this.isRealAnalysis,
    required this.personSubject,
  });

  final String voiceInstruction;
  final String lightingStatus;
  final AIStatus lightingLevel;
  final String stabilityStatus;
  final AIStatus stabilityLevel;
  final String compositionStatus;
  final AIStatus compositionLevel;
  final AxisDirection? suggestedDirection;
  final ReadinessState readiness;
  final bool isRealAnalysis;
  final HumanSubject personSubject;
}

/// Photography Guidance Engine: translates real-time human pose understanding,
/// frame analysis, and selected style into actionable photography guidance.
abstract final class PhotographyGuidanceEngine {
  /// Intelligent evaluation combining real human subject detection + pose landmarks + style rules.
  static GuidanceState evaluateFrame({
    required FrameAnalysisResult frame,
    required String style,
  }) {
    final String normalizedStyle = style.toLowerCase();
    final HumanSubject person = frame.personSubject;

    // 1. Evaluate Lighting
    final (String lightText, AIStatus lightStatus) =
        switch (frame.lightingCondition) {
      LightingCondition.tooDark => (
          'Lighting: Too Dark',
          AIStatus.poor,
        ),
      LightingCondition.tooBright => (
          'Lighting: Too Bright',
          AIStatus.warning,
        ),
      LightingCondition.good => (
          'Lighting: Good',
          AIStatus.good,
        ),
    };

    // 2. Evaluate Subject Presence, Pose & Composition
    String compositionText = 'Composition: Good';
    AIStatus compositionStatus = AIStatus.good;
    AxisDirection? direction;
    String voice = '"Great framing! Ready to capture"';
    ReadinessState readiness = ReadinessState.ready;

    if (!person.isPersonDetected) {
      if (normalizedStyle == 'landscape') {
        // Landscape mode allows no-person scenes intentionally!
        compositionText = 'Landscape: Horizon Level';
        compositionStatus = AIStatus.good;
        voice = '"Stunning vista framing!"';
        readiness = ReadinessState.ready;
      } else {
        compositionText = 'No Person Detected';
        compositionStatus = AIStatus.warning;
        voice = '"Step into the frame"';
        readiness = ReadinessState.adjusting;
      }
    } else {
      // Person is detected: check pose, posture & spatial framing
      final landmarks = person.landmarks;

      // Distance / Size check
      if (frame.distance == SubjectDistance.tooFar) {
        direction = AxisDirection.up;
        compositionText = 'Subject: Too Far';
        compositionStatus = AIStatus.warning;
        voice = '"Move a little closer"';
        readiness = ReadinessState.adjusting;
      } else if (frame.distance == SubjectDistance.tooClose) {
        direction = AxisDirection.down;
        compositionText = 'Subject: Too Close';
        compositionStatus = AIStatus.warning;
        voice = '"Step back slightly"';
        readiness = ReadinessState.adjusting;
      } else if (landmarks != null && !landmarks.isShouldersLevel) {
        // Posture / Shoulder tilt check
        compositionText = 'Pose: Adjust Posture';
        compositionStatus = AIStatus.warning;
        voice = '"Relax your shoulders"';
        readiness = ReadinessState.adjusting;
      } else {
        // Style-specific pose & composition rules
        switch (normalizedStyle) {
          case 'portrait':
            if (landmarks?.head != null && landmarks!.head!.dy > 0.45) {
              direction = AxisDirection.up;
              compositionText = 'Portrait: Low Headroom';
              compositionStatus = AIStatus.warning;
              voice = '"Keep your face near the upper third"';
              readiness = ReadinessState.adjusting;
            } else if (frame.horizontalPosition == SubjectHorizontalPosition.left) {
              direction = AxisDirection.right;
              compositionText = 'Portrait: Move Right';
              compositionStatus = AIStatus.warning;
              voice = '"Move slightly right"';
              readiness = ReadinessState.adjusting;
            } else if (frame.horizontalPosition == SubjectHorizontalPosition.right) {
              direction = AxisDirection.left;
              compositionText = 'Portrait: Move Left';
              compositionStatus = AIStatus.warning;
              voice = '"Move slightly left"';
              readiness = ReadinessState.adjusting;
            } else {
              compositionText = 'Good Portrait Pose';
              compositionStatus = AIStatus.good;
              voice = '"Good portrait framing"';
              readiness = ReadinessState.ready;
            }

          case 'cinematic':
            if (frame.horizontalPosition == SubjectHorizontalPosition.center) {
              direction = AxisDirection.right;
              compositionText = 'Cinematic: Rule of Thirds';
              compositionStatus = AIStatus.warning;
              voice = '"Shift slightly to the side"';
              readiness = ReadinessState.adjusting;
            } else {
              compositionText = 'Cinematic: Rule of Thirds';
              compositionStatus = AIStatus.good;
              voice = '"Good cinematic framing"';
              readiness = ReadinessState.ready;
            }

          case 'travel':
            if (frame.distance == SubjectDistance.tooClose) {
              direction = AxisDirection.down;
              compositionText = 'Travel: Environmental';
              compositionStatus = AIStatus.warning;
              voice = '"Keep yourself and the background visible"';
              readiness = ReadinessState.adjusting;
            } else {
              compositionText = 'Travel: Environmental';
              compositionStatus = AIStatus.good;
              voice = '"Vibrant travel framing!"';
              readiness = ReadinessState.ready;
            }

          default: // Natural
            if (frame.horizontalPosition == SubjectHorizontalPosition.left) {
              direction = AxisDirection.right;
              compositionText = 'Natural: Move Right';
              compositionStatus = AIStatus.warning;
              voice = '"Move slightly right"';
              readiness = ReadinessState.adjusting;
            } else if (frame.horizontalPosition == SubjectHorizontalPosition.right) {
              direction = AxisDirection.left;
              compositionText = 'Natural: Move Left';
              compositionStatus = AIStatus.warning;
              voice = '"Move slightly left"';
              readiness = ReadinessState.adjusting;
            } else {
              compositionText = 'Natural: Balanced';
              compositionStatus = AIStatus.good;
              voice = '"Relax and hold your position"';
              readiness = ReadinessState.ready;
            }
        }
      }
    }

    // Override voice if lighting is bad
    if (frame.lightingCondition == LightingCondition.tooDark) {
      voice = '"Scene is dark, move toward light"';
      readiness = ReadinessState.adjusting;
    } else if (frame.lightingCondition == LightingCondition.tooBright) {
      voice = '"Scene is very bright, reduce glare"';
      readiness = ReadinessState.adjusting;
    }

    return GuidanceState(
      voiceInstruction: voice,
      lightingStatus: lightText,
      lightingLevel: lightStatus,
      stabilityStatus: 'Stability: Good',
      stabilityLevel: AIStatus.good,
      compositionStatus: compositionText,
      compositionLevel: compositionStatus,
      suggestedDirection: direction,
      readiness: readiness,
      isRealAnalysis: true,
      personSubject: person,
    );
  }

  /// Fallback guidance evaluation when frame streaming is unavailable on device/emulator.
  static GuidanceState getFallbackGuidance({
    required String style,
    required int stepIndex,
  }) {
    final normalized = style.toLowerCase();
    final list = _fallbackGuidanceMap[normalized] ?? _fallbackGuidanceMap['natural']!;
    return list[stepIndex % list.length];
  }

  static const Map<String, List<GuidanceState>> _fallbackGuidanceMap = {
    'cinematic': [
      GuidanceState(
        voiceInstruction: '"Keep camera level for cinematic ratio"',
        lightingStatus: 'Lighting: Good',
        lightingLevel: AIStatus.good,
        stabilityStatus: 'Stability: Good',
        stabilityLevel: AIStatus.good,
        compositionStatus: 'Rule of Thirds',
        compositionLevel: AIStatus.good,
        suggestedDirection: AxisDirection.right,
        readiness: ReadinessState.adjusting,
        isRealAnalysis: false,
        personSubject: HumanSubject(isPersonDetected: true, confidence: 0.8),
      ),
      GuidanceState(
        voiceInstruction: '"Good cinematic framing"',
        lightingStatus: 'Lighting: Optimal',
        lightingLevel: AIStatus.good,
        stabilityStatus: 'Stability: Steady',
        stabilityLevel: AIStatus.good,
        compositionStatus: 'Framing: Excellent',
        compositionLevel: AIStatus.good,
        suggestedDirection: null,
        readiness: ReadinessState.ready,
        isRealAnalysis: false,
        personSubject: HumanSubject(isPersonDetected: true, confidence: 0.9),
      ),
    ],
    'portrait': [
      GuidanceState(
        voiceInstruction: '"Keep your face near the upper third"',
        lightingStatus: 'Lighting: Soft',
        lightingLevel: AIStatus.good,
        stabilityStatus: 'Stability: Good',
        stabilityLevel: AIStatus.good,
        compositionStatus: 'Eye Level: Good',
        compositionLevel: AIStatus.good,
        suggestedDirection: AxisDirection.up,
        readiness: ReadinessState.adjusting,
        isRealAnalysis: false,
        personSubject: HumanSubject(isPersonDetected: true, confidence: 0.8),
      ),
      GuidanceState(
        voiceInstruction: '"Good portrait framing"',
        lightingStatus: 'Lighting: Excellent',
        lightingLevel: AIStatus.good,
        stabilityStatus: 'Stability: Steady',
        stabilityLevel: AIStatus.good,
        compositionStatus: 'Portrait: Perfect',
        compositionLevel: AIStatus.good,
        suggestedDirection: null,
        readiness: ReadinessState.ready,
        isRealAnalysis: false,
        personSubject: HumanSubject(isPersonDetected: true, confidence: 0.9),
      ),
    ],
    'landscape': [
      GuidanceState(
        voiceInstruction: '"Keep horizon level"',
        lightingStatus: 'Lighting: Outdoor',
        lightingLevel: AIStatus.good,
        stabilityStatus: 'Stability: Good',
        stabilityLevel: AIStatus.good,
        compositionStatus: 'Horizon: Level',
        compositionLevel: AIStatus.good,
        suggestedDirection: AxisDirection.up,
        readiness: ReadinessState.adjusting,
        isRealAnalysis: false,
        personSubject: HumanSubject(isPersonDetected: false, confidence: 0.0),
      ),
      GuidanceState(
        voiceInstruction: '"Stunning vista framing!"',
        lightingStatus: 'Lighting: Perfect',
        lightingLevel: AIStatus.good,
        stabilityStatus: 'Stability: Steady',
        stabilityLevel: AIStatus.good,
        compositionStatus: 'Landscape: Balanced',
        compositionLevel: AIStatus.good,
        suggestedDirection: null,
        readiness: ReadinessState.ready,
        isRealAnalysis: false,
        personSubject: HumanSubject(isPersonDetected: false, confidence: 0.0),
      ),
    ],
    'natural': [
      GuidanceState(
        voiceInstruction: '"Move slightly right"',
        lightingStatus: 'Lighting: Good',
        lightingLevel: AIStatus.good,
        stabilityStatus: 'Stability: Good',
        stabilityLevel: AIStatus.good,
        compositionStatus: 'Composition: Adjust',
        compositionLevel: AIStatus.warning,
        suggestedDirection: AxisDirection.right,
        readiness: ReadinessState.adjusting,
        isRealAnalysis: false,
        personSubject: HumanSubject(isPersonDetected: true, confidence: 0.75),
      ),
      GuidanceState(
        voiceInstruction: '"Relax and hold your position"',
        lightingStatus: 'Lighting: Ideal',
        lightingLevel: AIStatus.good,
        stabilityStatus: 'Stability: Steady',
        stabilityLevel: AIStatus.good,
        compositionStatus: 'Composition: Great',
        compositionLevel: AIStatus.good,
        suggestedDirection: null,
        readiness: ReadinessState.ready,
        isRealAnalysis: false,
        personSubject: HumanSubject(isPersonDetected: true, confidence: 0.88),
      ),
    ],
    'travel': [
      GuidanceState(
        voiceInstruction: '"Keep yourself and the background visible"',
        lightingStatus: 'Lighting: Dynamic',
        lightingLevel: AIStatus.good,
        stabilityStatus: 'Stability: Good',
        stabilityLevel: AIStatus.good,
        compositionStatus: 'Background: Visible',
        compositionLevel: AIStatus.good,
        suggestedDirection: AxisDirection.down,
        readiness: ReadinessState.adjusting,
        isRealAnalysis: false,
        personSubject: HumanSubject(isPersonDetected: true, confidence: 0.8),
      ),
      GuidanceState(
        voiceInstruction: '"Vibrant travel framing!"',
        lightingStatus: 'Lighting: Excellent',
        lightingLevel: AIStatus.good,
        stabilityStatus: 'Stability: Steady',
        stabilityLevel: AIStatus.good,
        compositionStatus: 'Travel Shot: Perfect',
        compositionLevel: AIStatus.good,
        suggestedDirection: null,
        readiness: ReadinessState.ready,
        isRealAnalysis: false,
        personSubject: HumanSubject(isPersonDetected: true, confidence: 0.9),
      ),
    ],
  };
}
