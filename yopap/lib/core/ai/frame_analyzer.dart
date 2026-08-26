import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'pose_detector.dart';

/// Lighting condition analysis result.
enum LightingCondition {
  tooDark,
  good,
  tooBright,
}

/// Subject position in the 3x3 camera frame grid.
enum SubjectHorizontalPosition {
  left,
  center,
  right,
  none,
}

enum SubjectVerticalPosition {
  top,
  middle,
  bottom,
  none,
}

/// Distance / size estimation of the subject in frame.
enum SubjectDistance {
  tooClose,
  optimal,
  tooFar,
  unknown,
}

/// Result of analyzing a single camera frame (including human pose understanding).
class FrameAnalysisResult {
  const FrameAnalysisResult({
    required this.luminance,
    required this.lightingCondition,
    required this.isSubjectDetected,
    required this.horizontalPosition,
    required this.verticalPosition,
    required this.distance,
    required this.personSubject,
    required this.analysisTimestamp,
  });

  final double luminance; // 0 to 255
  final LightingCondition lightingCondition;
  final bool isSubjectDetected;
  final SubjectHorizontalPosition horizontalPosition;
  final SubjectVerticalPosition verticalPosition;
  final SubjectDistance distance;
  final HumanSubject personSubject;
  final DateTime analysisTimestamp;

  /// Default / initial analysis state when frame is loading or offline.
  factory FrameAnalysisResult.initial() {
    return FrameAnalysisResult(
      luminance: 128.0,
      lightingCondition: LightingCondition.good,
      isSubjectDetected: true,
      horizontalPosition: SubjectHorizontalPosition.center,
      verticalPosition: SubjectVerticalPosition.middle,
      distance: SubjectDistance.optimal,
      personSubject: const HumanSubject(
        isPersonDetected: true,
        confidence: 0.85,
      ),
      analysisTimestamp: DateTime.now(),
    );
  }
}

/// Fast, on-device, zero-cloud frame analysis service with human subject & pose detector integration.
class OnDeviceFrameAnalyzer {
  bool _isProcessing = false;
  DateTime _lastProcessedTime = DateTime.fromMillisecondsSinceEpoch(0);

  /// Throttling interval in milliseconds (process max ~3 frames per second to avoid UI lag).
  final int throttleMs;

  OnDeviceFrameAnalyzer({this.throttleMs = 350});

  /// Analyzes a [CameraImage] frame asynchronously if throttling window allows.
  /// Returns null if frame is skipped due to throttling or error.
  Future<FrameAnalysisResult?> processFrame(CameraImage image) async {
    final now = DateTime.now();
    if (_isProcessing ||
        now.difference(_lastProcessedTime).inMilliseconds < throttleMs) {
      return null;
    }

    _isProcessing = true;
    _lastProcessedTime = now;

    try {
      final result = await compute(_analyzeImageBuffer, image);
      return result;
    } catch (_) {
      return null;
    } finally {
      _isProcessing = false;
    }
  }

  /// Isolated computational analysis on camera plane buffer.
  static FrameAnalysisResult _analyzeImageBuffer(CameraImage image) {
    if (image.planes.isEmpty || image.planes[0].bytes.isEmpty) {
      return FrameAnalysisResult.initial();
    }

    final Uint8List bytes = image.planes[0].bytes;
    final int width = image.width;
    final int height = image.height;
    final int totalPixels = bytes.length;

    // 1. Calculate overall luminance by strided sampling
    int sumLuminance = 0;
    int samples = 0;
    final int step = (totalPixels / 2000).clamp(1, 100).toInt();

    for (int i = 0; i < totalPixels; i += step) {
      sumLuminance += bytes[i];
      samples++;
    }

    final double avgLuminance =
        samples > 0 ? sumLuminance / samples : 128.0;

    // Determine Lighting Condition
    final LightingCondition lighting = switch (avgLuminance) {
      < 55.0 => LightingCondition.tooDark,
      > 210.0 => LightingCondition.tooBright,
      _ => LightingCondition.good,
    };

    // 2. Spatial Grid Analysis (3x3 grid)
    final gridVariance = List.generate(3, (_) => List.generate(3, (_) => 0.0));
    final gridAvg = List.generate(3, (_) => List.generate(3, (_) => 0.0));

    final rowStep = height ~/ 3;
    final colStep = width ~/ 3;

    if (rowStep > 0 && colStep > 0) {
      for (int r = 0; r < 3; r++) {
        for (int c = 0; c < 3; c++) {
          int regionSum = 0;
          int regionSamples = 0;

          final startY = r * rowStep;
          final endY = (r + 1) * rowStep;
          final startX = c * colStep;
          final endX = (c + 1) * colStep;

          for (int y = startY; y < endY; y += 4) {
            final rowOffset = y * width;
            for (int x = startX; x < endX; x += 4) {
              final idx = rowOffset + x;
              if (idx < totalPixels) {
                regionSum += bytes[idx];
                regionSamples++;
              }
            }
          }

          final regionMean =
              regionSamples > 0 ? regionSum / regionSamples : avgLuminance;
          gridAvg[r][c] = regionMean;

          // Variance check for detail/edge presence
          double varSum = 0;
          for (int y = startY; y < endY; y += 8) {
            final rowOffset = y * width;
            for (int x = startX; x < endX; x += 8) {
              final idx = rowOffset + x;
              if (idx < totalPixels) {
                final diff = bytes[idx] - regionMean;
                varSum += diff * diff;
              }
            }
          }
          gridVariance[r][c] = varSum / (regionSamples > 0 ? regionSamples : 1);
        }
      }
    }

    // 3. Human subject & pose detection
    final HumanSubject person = OnDeviceHumanSubjectDetector.detectFromImage(image);

    int maxR = 1;
    int maxC = 1;
    double maxVar = -1;
    double totalGridVar = 0;

    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        final v = gridVariance[r][c];
        totalGridVar += v;
        if (v > maxVar) {
          maxVar = v;
          maxR = r;
          maxC = c;
        }
      }
    }

    final bool isSubjectDetected = person.isPersonDetected || (totalGridVar > 40.0);

    final SubjectHorizontalPosition hPos = !isSubjectDetected
        ? SubjectHorizontalPosition.none
        : switch (maxC) {
            0 => SubjectHorizontalPosition.left,
            1 => SubjectHorizontalPosition.center,
            2 => SubjectHorizontalPosition.right,
            _ => SubjectHorizontalPosition.center,
          };

    final SubjectVerticalPosition vPos = !isSubjectDetected
        ? SubjectVerticalPosition.none
        : switch (maxR) {
            0 => SubjectVerticalPosition.top,
            1 => SubjectVerticalPosition.middle,
            2 => SubjectVerticalPosition.bottom,
            _ => SubjectVerticalPosition.middle,
          };

    final SubjectDistance dist = !isSubjectDetected
        ? SubjectDistance.unknown
        : (maxVar > 1200.0
            ? SubjectDistance.tooClose
            : (maxVar < 150.0 ? SubjectDistance.tooFar : SubjectDistance.optimal));

    return FrameAnalysisResult(
      luminance: avgLuminance,
      lightingCondition: lighting,
      isSubjectDetected: isSubjectDetected,
      horizontalPosition: hPos,
      verticalPosition: vPos,
      distance: dist,
      personSubject: person,
      analysisTimestamp: DateTime.now(),
    );
  }
}
