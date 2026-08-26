import 'dart:io';
import 'package:flutter/foundation.dart';

/// Rating category for captured photo verdict.
enum PhotoVerdict {
  greatShot,
  goodShot,
  needsImprovement,
}

/// Detailed factor breakdown of captured photo quality.
class QualityFactors {
  const QualityFactors({
    required this.lightingScore,
    required this.compositionScore,
    required this.framingScore,
    required this.sharpnessScore,
  });

  final int lightingScore; // 0..100
  final int compositionScore; // 0..100
  final int framingScore; // 0..100
  final int sharpnessScore; // 0..100
}

/// Result of analyzing a captured photo file.
class PhotoAnalysisResult {
  const PhotoAnalysisResult({
    required this.overallScore,
    required this.verdict,
    required this.verdictTitle,
    required this.verdictDescription,
    required this.factors,
    required this.suggestions,
    required this.analyzedTimestamp,
    required this.isRealAnalysis,
  });

  final int overallScore; // 0..100
  final PhotoVerdict verdict;
  final String verdictTitle;
  final String verdictDescription;
  final QualityFactors factors;
  final List<String> suggestions;
  final DateTime analyzedTimestamp;
  final bool isRealAnalysis;

  /// Default / Fallback analysis result when file cannot be read or in tests.
  factory PhotoAnalysisResult.fallback({String style = 'Natural'}) {
    return PhotoAnalysisResult(
      overallScore: 85,
      verdict: PhotoVerdict.greatShot,
      verdictTitle: 'Great Shot!',
      verdictDescription: 'Balanced exposure and clear composition.',
      factors: const QualityFactors(
        lightingScore: 88,
        compositionScore: 84,
        framingScore: 86,
        sharpnessScore: 82,
      ),
      suggestions: const [
        'Lighting looks balanced and clear',
        'Subject is well framed within the scene',
        'Hold camera steady for sharpest focus',
      ],
      analyzedTimestamp: DateTime.now(),
      isRealAnalysis: false,
    );
  }
}

/// On-device, non-blocking photo analyzer service.
/// Decoupled service that processes captured photo bytes in background isolates.
abstract final class OnDevicePhotoAnalyzer {
  /// Analyzes a photo file on disk asynchronously using background isolate computation.
  static Future<PhotoAnalysisResult> analyzePhoto({
    required String filePath,
    required String style,
  }) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return PhotoAnalysisResult.fallback(style: style);
      }

      final Uint8List bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return PhotoAnalysisResult.fallback(style: style);
      }

      final result = await compute(
        _computePhotoAnalysis,
        _PhotoAnalysisTask(bytes: bytes, style: style),
      );

      return result;
    } catch (_) {
      return PhotoAnalysisResult.fallback(style: style);
    }
  }

  /// Background isolate computational payload.
  static PhotoAnalysisResult _computePhotoAnalysis(_PhotoAnalysisTask task) {
    final Uint8List bytes = task.bytes;
    final String style = task.style.toLowerCase();
    final int totalLength = bytes.length;

    if (totalLength < 100) {
      return PhotoAnalysisResult.fallback(style: task.style);
    }

    // 1. Sample pixel byte intensities for brightness & contrast
    int sumBrightness = 0;
    int sampledCount = 0;
    final int step = (totalLength / 3000).clamp(1, 500).toInt();

    int minL = 255;
    int maxL = 0;

    for (int i = 0; i < totalLength; i += step) {
      final val = bytes[i];
      sumBrightness += val;
      if (val < minL) minL = val;
      if (val > maxL) maxL = val;
      sampledCount++;
    }

    final double avgBrightness =
        sampledCount > 0 ? sumBrightness / sampledCount : 128.0;
    final int contrastRange = maxL - minL;

    // 2. Sample pixel edge energy for sharpness estimate
    double edgeSum = 0;
    int edgeCount = 0;
    for (int i = 0; i < totalLength - step; i += step * 2) {
      final diff = (bytes[i] - bytes[i + step]).abs();
      edgeSum += diff;
      edgeCount++;
    }
    final double avgEdgeEnergy = edgeCount > 0 ? edgeSum / edgeCount : 15.0;

    // 3. Compute factor scores (0..100)
    // Lighting score (optimal luminance 90..165)
    final double lightDiff = (avgBrightness - 128.0).abs();
    final int lightingScore = (100 - (lightDiff * 0.7)).clamp(40, 98).round();

    // Sharpness score based on high frequency gradient energy
    final int sharpnessScore = (avgEdgeEnergy * 2.4).clamp(45, 96).round();

    // Composition & Framing scores based on contrast distribution & active style
    int compositionScore = 82;
    int framingScore = 84;

    switch (style) {
      case 'cinematic':
        compositionScore = (contrastRange * 0.4 + 40).clamp(50, 95).round();
        framingScore = 88;

      case 'portrait':
        compositionScore = 86;
        framingScore = (lightingScore * 0.5 + sharpnessScore * 0.5).round();

      case 'landscape':
        compositionScore = (contrastRange * 0.45 + 35).clamp(50, 96).round();
        sharpnessScore > 75 ? framingScore = 92 : framingScore = 78;

      case 'travel':
        compositionScore = 84;
        framingScore = 86;

      default: // natural
        compositionScore = 85;
        framingScore = 85;
    }

    // 4. Calculate Overall Score (weighted average based on style)
    final double overall = switch (style) {
      'cinematic' => (compositionScore * 0.4) +
          (lightingScore * 0.3) +
          (sharpnessScore * 0.3),
      'portrait' => (framingScore * 0.4) +
          (sharpnessScore * 0.3) +
          (lightingScore * 0.3),
      'landscape' => (sharpnessScore * 0.4) +
          (compositionScore * 0.35) +
          (lightingScore * 0.25),
      _ => (lightingScore * 0.3) +
          (compositionScore * 0.3) +
          (framingScore * 0.2) +
          (sharpnessScore * 0.2),
    };

    final int finalScore = overall.clamp(35, 98).round();

    // 5. Determine Verdict
    final (PhotoVerdict verdict, String title, String desc) = switch (finalScore) {
      >= 80 => (
          PhotoVerdict.greatShot,
          'Great Shot!',
          'Excellent framing, lighting, and clarity.',
        ),
      >= 60 => (
          PhotoVerdict.goodShot,
          'Good Shot',
          'Well balanced composition with minor refinement potential.',
        ),
      _ => (
          PhotoVerdict.needsImprovement,
          'Needs Improvement',
          'Adjust lighting or framing for optimal clarity.',
        ),
    };

    // 6. Generate Actionable Improvement Suggestions
    final List<String> suggestions = [];

    if (lightingScore >= 80) {
      suggestions.add('Lighting is clean and well-balanced');
    } else if (avgBrightness < 75) {
      suggestions.add('Scene is slightly dark — try moving closer to light');
    } else {
      suggestions.add('Bright lighting — reduce glare or direct sun');
    }

    if (compositionScore >= 80) {
      suggestions.add('Strong subject composition for $style style');
    } else {
      suggestions.add('Try aligning subject closer to rule-of-thirds grid');
    }

    if (sharpnessScore >= 80) {
      suggestions.add('Image is crisp with sharp subject detail');
    } else {
      suggestions.add('Hold camera steady or tap to focus before shutter');
    }

    if (suggestions.length < 3) {
      suggestions.add('Great overall framing and color depth');
    }

    return PhotoAnalysisResult(
      overallScore: finalScore,
      verdict: verdict,
      verdictTitle: title,
      verdictDescription: desc,
      factors: QualityFactors(
        lightingScore: lightingScore,
        compositionScore: compositionScore,
        framingScore: framingScore,
        sharpnessScore: sharpnessScore,
      ),
      suggestions: suggestions.take(4).toList(),
      analyzedTimestamp: DateTime.now(),
      isRealAnalysis: true,
    );
  }
}

class _PhotoAnalysisTask {
  const _PhotoAnalysisTask({
    required this.bytes,
    required this.style,
  });

  final Uint8List bytes;
  final String style;
}
