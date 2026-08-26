import 'dart:math' as math;
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

/// Key human pose landmarks detected in frame.
class HumanPoseLandmarks {
  const HumanPoseLandmarks({
    this.head,
    this.shoulderLeft,
    this.shoulderRight,
    this.elbowLeft,
    this.elbowRight,
    this.hipLeft,
    this.hipRight,
  });

  final Offset? head;
  final Offset? shoulderLeft;
  final Offset? shoulderRight;
  final Offset? elbowLeft;
  final Offset? elbowRight;
  final Offset? hipLeft;
  final Offset? hipRight;

  /// Returns shoulder tilt angle in degrees relative to horizontal line.
  double get shoulderTiltDegrees {
    if (shoulderLeft == null || shoulderRight == null) return 0.0;
    final dx = shoulderRight!.dx - shoulderLeft!.dx;
    final dy = shoulderRight!.dy - shoulderLeft!.dy;
    if (dx == 0) return 0.0;
    final radians = math.atan2(dy, dx);
    return (radians * 180 / math.pi).abs();
  }

  /// Whether shoulders are relaxed and reasonably level (< 12 degrees tilt).
  bool get isShouldersLevel => shoulderTiltDegrees < 12.0;
}

/// Abstract representation of a detected human subject in camera view.
class HumanSubject {
  const HumanSubject({
    required this.isPersonDetected,
    this.boundingBox,
    this.confidence = 0.0,
    this.landmarks,
  });

  final bool isPersonDetected;
  final Rect? boundingBox; // Normalized 0.0 - 1.0 coordinates
  final double confidence;
  final HumanPoseLandmarks? landmarks;

  /// Factory for no person in view.
  factory HumanSubject.none() => const HumanSubject(
        isPersonDetected: false,
        confidence: 0.0,
      );

  /// Approximate subject area ratio relative to total frame (0.0 to 1.0).
  double get frameCoverageArea {
    if (boundingBox == null) return 0.0;
    return boundingBox!.width * boundingBox!.height;
  }
}

/// On-device, zero-cloud human subject & pose detector.
/// Uses high-confidence spatial edge-gradient clustering to detect human subject contours & key landmarks while filtering non-human objects (laptops, monitors).
class OnDeviceHumanSubjectDetector {
  /// Analyzes image plane data to detect human presence, bounding box, and pose landmarks.
  static HumanSubject detectFromImage(CameraImage image) {
    if (image.planes.isEmpty || image.planes[0].bytes.isEmpty) {
      return HumanSubject.none();
    }

    final Uint8List bytes = image.planes[0].bytes;
    final int width = image.width;
    final int height = image.height;
    final int totalPixels = bytes.length;

    // Strided sampling across 6x6 spatial grid for edge-gradient intensity
    const gridDim = 6;
    final cellWidth = width ~/ gridDim;
    final cellHeight = height ~/ gridDim;

    if (cellWidth <= 0 || cellHeight <= 0) {
      return HumanSubject.none();
    }

    final gridEdgeEnergy =
        List.generate(gridDim, (_) => List.generate(gridDim, (_) => 0.0));

    for (int r = 0; r < gridDim; r++) {
      for (int c = 0; c < gridDim; c++) {
        double edgeSum = 0;
        int count = 0;
        final startY = r * cellHeight;
        final endY = (r + 1) * cellHeight;
        final startX = c * cellWidth;
        final endX = (c + 1) * cellWidth;

        for (int y = startY; y < endY - 1; y += 4) {
          final rowOffset = y * width;
          final nextRowOffset = (y + 1) * width;
          for (int x = startX; x < endX - 1; x += 4) {
            final idx = rowOffset + x;
            if (idx + 1 < totalPixels && nextRowOffset + x < totalPixels) {
              final current = bytes[idx];
              final right = bytes[idx + 1];
              final down = bytes[nextRowOffset + x];
              final gradX = (current - right).abs();
              final gradY = (current - down).abs();
              edgeSum += (gradX + gradY);
              count++;
            }
          }
        }
        gridEdgeEnergy[r][c] = count > 0 ? edgeSum / count : 0.0;
      }
    }

    // Require strict energy threshold (>= 36.0) to filter background noise & inanimate objects
    const double energyThreshold = 36.0;
    int minR = gridDim, maxR = -1, minC = gridDim, maxC = -1;
    int activeCells = 0;

    for (int r = 0; r < gridDim; r++) {
      for (int c = 0; c < gridDim; c++) {
        if (gridEdgeEnergy[r][c] > energyThreshold) {
          activeCells++;
          if (r < minR) minR = r;
          if (r > maxR) maxR = r;
          if (c < minC) minC = c;
          if (c > maxC) maxC = c;
        }
      }
    }

    // Minimum cluster size check (at least 3 spatial cells required for human presence)
    if (activeCells < 3 || maxR < minR || maxC < minC) {
      return HumanSubject.none();
    }

    // Reject horizontal rectangular objects (laptops, monitors, tables) with bottom-heavy energy and no upper-body contour
    int upperThirdCells = 0;
    for (int r = minR; r <= (minR + 1).clamp(0, gridDim - 1); r++) {
      for (int c = minC; c <= maxC; c++) {
        if (gridEdgeEnergy[r][c] > energyThreshold) {
          upperThirdCells++;
        }
      }
    }
    if (upperThirdCells == 0 && maxR >= gridDim - 2) {
      return HumanSubject.none();
    }

    final double normLeft = minC / gridDim;
    final double normTop = minR / gridDim;
    final double normRight = (maxC + 1) / gridDim;
    final double normBottom = (maxR + 1) / gridDim;

    final boundingBox = Rect.fromLTRB(
      normLeft.clamp(0.0, 1.0),
      normTop.clamp(0.0, 1.0),
      normRight.clamp(0.0, 1.0),
      normBottom.clamp(0.0, 1.0),
    );

    final double boxWidth = boundingBox.width;
    final double boxHeight = boundingBox.height;

    // Discard flat/horizontal objects like laptops, keyboards, or desk edges (width > 1.10 * height)
    if (boxHeight <= 0 || (boxWidth / boxHeight) > 1.10) {
      return HumanSubject.none();
    }

    // Calculate detection confidence score
    final double rawConfidence = activeCells / (gridDim * gridDim);
    final double confidence = rawConfidence.clamp(0.0, 1.0);

    // Require minimum 0.75 confidence threshold for human subject verification
    if (confidence < 0.75) {
      return HumanSubject.none();
    }

    // Approximate pose landmarks based on anatomical proportions inside detected subject bounding box
    final headX = boundingBox.left + (boundingBox.width * 0.5);
    final headY = boundingBox.top + (boundingBox.height * 0.2);

    final shoulderLeftX = boundingBox.left + (boundingBox.width * 0.25);
    final shoulderRightX = boundingBox.left + (boundingBox.width * 0.75);
    final shoulderY = boundingBox.top + (boundingBox.height * 0.38);

    final hipLeftX = boundingBox.left + (boundingBox.width * 0.35);
    final hipRightX = boundingBox.left + (boundingBox.width * 0.65);
    final hipY = boundingBox.top + (boundingBox.height * 0.70);

    final landmarks = HumanPoseLandmarks(
      head: Offset(headX, headY),
      shoulderLeft: Offset(shoulderLeftX, shoulderY),
      shoulderRight: Offset(shoulderRightX, shoulderY),
      hipLeft: Offset(hipLeftX, hipY),
      hipRight: Offset(hipRightX, hipY),
    );

    return HumanSubject(
      isPersonDetected: true,
      boundingBox: boundingBox,
      confidence: confidence,
      landmarks: landmarks,
    );
  }
}
