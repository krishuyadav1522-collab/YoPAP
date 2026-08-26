import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/ai/photo_analyzer.dart';
import '../../core/theme/app_theme.dart';
import '../../app.dart';

/// Screen 6 — Photo Review Screen with AI Photo Intelligence.
///
/// Displays captured photo in native aspect ratio without distortion or cropping,
/// quality score (0-100), factor breakdowns, verdict badge, and actionable improvement suggestions.
class PhotoReviewScreen extends StatefulWidget {
  const PhotoReviewScreen({super.key});

  @override
  State<PhotoReviewScreen> createState() => _PhotoReviewScreenState();
}

class _PhotoReviewScreenState extends State<PhotoReviewScreen> {
  PhotoAnalysisResult? _analysisResult;
  bool _isAnalyzing = true;
  String? _imagePath;
  final String _selectedStyle = 'Natural';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_imagePath == null) {
      final arg = ModalRoute.of(context)?.settings.arguments;
      if (arg is String) {
        _imagePath = arg;
      }
      _analyzePhoto();
    }
  }

  Future<void> _analyzePhoto() async {
    setState(() {
      _isAnalyzing = true;
    });

    if (_imagePath != null && _imagePath!.isNotEmpty) {
      final result = await OnDevicePhotoAnalyzer.analyzePhoto(
        filePath: _imagePath!,
        style: _selectedStyle,
      );
      if (mounted) {
        setState(() {
          _analysisResult = result;
          _isAnalyzing = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _analysisResult = PhotoAnalysisResult.fallback(style: _selectedStyle);
          _isAnalyzing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasImageFile = _imagePath != null &&
        _imagePath!.isNotEmpty &&
        File(_imagePath!).existsSync();

    final result = _analysisResult ?? PhotoAnalysisResult.fallback();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Photo Intelligence Review',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Captured Photo Preview Card (Native Aspect Ratio) ─────────
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D0D15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: YoPAPColors.border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Photo Image preserving native geometry (BoxFit.contain)
                      if (hasImageFile)
                        InteractiveViewer(
                          child: Center(
                            child: Image.file(
                              File(_imagePath!),
                              fit: BoxFit.contain,
                            ),
                          ),
                        )
                      else ...[
                        Container(
                          decoration: const BoxDecoration(
                            gradient: RadialGradient(
                              center: Alignment(0, -0.3),
                              radius: 0.9,
                              colors: [
                                Color(0xFF1A1A28),
                                Color(0xFF08080F),
                              ],
                            ),
                          ),
                        ),
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.image_outlined,
                                color: YoPAPColors.gold.withValues(alpha: 0.4),
                                size: 72,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Photo Preview',
                                style: YoPAPTextStyles.bodyLarge.copyWith(
                                  color: YoPAPColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Verdict Badge (Top Right)
                      if (!_isAnalyzing)
                        Positioned(
                          top: 14,
                          right: 14,
                          child: _VerdictBadge(result: result),
                        ),

                      // Overall Score Badge (Top Left)
                      if (!_isAnalyzing)
                        Positioned(
                          top: 14,
                          left: 14,
                          child: _OverallScoreBadge(score: result.overallScore),
                        ),

                      // Loading Overlay
                      if (_isAnalyzing)
                        Container(
                          color: Colors.black.withValues(alpha: 0.55),
                          child: const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(color: YoPAPColors.gold),
                                SizedBox(height: 14),
                                Text(
                                  'Analyzing Captured Photo...',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // ── AI Feedback & Quality Factor Breakdown Sheet ──────────────
            if (!_isAnalyzing)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: YoPAPColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: YoPAPColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Factor breakdown chips
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _FactorChip(
                            label: 'Lighting',
                            score: result.factors.lightingScore),
                        _FactorChip(
                            label: 'Composition',
                            score: result.factors.compositionScore),
                        _FactorChip(
                            label: 'Framing',
                            score: result.factors.framingScore),
                        _FactorChip(
                            label: 'Sharpness',
                            score: result.factors.sharpnessScore),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: YoPAPColors.border),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.auto_awesome,
                            color: YoPAPColors.gold, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'AI PHOTOGRAPHY FEEDBACK',
                          style: YoPAPTextStyles.labelGold.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...result.suggestions.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('• ',
                                style: TextStyle(
                                    color: YoPAPColors.gold,
                                    fontWeight: FontWeight.bold)),
                            Expanded(
                              child: Text(
                                s,
                                style: YoPAPTextStyles.bodyMedium.copyWith(
                                  color: YoPAPColors.textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // ── Action buttons ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 20),
              child: Row(
                children: [
                  // Retake
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Retake'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: YoPAPColors.textPrimary,
                        side: const BorderSide(color: YoPAPColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Save
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _onSave(context),
                      icon: const Icon(Icons.save_alt, size: 18),
                      label: const Text('Save'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: YoPAPColors.gold,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onSave(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: YoPAPColors.gold, size: 18),
            SizedBox(width: 10),
            Text('Photo saved successfully'),
          ],
        ),
        backgroundColor: YoPAPColors.surface,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (route) => false,
    );
  }
}

class _OverallScoreBadge extends StatelessWidget {
  const _OverallScoreBadge({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: YoPAPColors.gold.withValues(alpha: 0.8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, color: YoPAPColors.gold, size: 14),
          const SizedBox(width: 5),
          Text(
            '$score / 100',
            style: const TextStyle(
              color: YoPAPColors.gold,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerdictBadge extends StatelessWidget {
  const _VerdictBadge({required this.result});

  final PhotoAnalysisResult result;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (result.verdict) {
      PhotoVerdict.greatShot => (YoPAPColors.gold, Icons.workspace_premium),
      PhotoVerdict.goodShot => (YoPAPColors.success, Icons.check_circle),
      PhotoVerdict.needsImprovement => (
          YoPAPColors.warning,
          Icons.error_outline
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            result.verdictTitle.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _FactorChip extends StatelessWidget {
  const _FactorChip({
    required this.label,
    required this.score,
  });

  final String label;
  final int score;

  @override
  Widget build(BuildContext context) {
    final Color color = score >= 80
        ? YoPAPColors.gold
        : (score >= 60 ? YoPAPColors.textSecondary : YoPAPColors.warning);

    return Column(
      children: [
        Text(
          label,
          style: YoPAPTextStyles.caption.copyWith(fontSize: 11),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: YoPAPColors.card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: YoPAPColors.border),
          ),
          child: Text(
            '$score',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
