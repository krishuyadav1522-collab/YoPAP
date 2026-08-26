import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/yopap_widgets.dart';
import '../../app.dart';

/// Screen 3 — Home Screen.
///
/// The main landing screen after permissions. Presents the YoPAP brand,
/// a cinematic hero area, and the primary CTA to start a photography session.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YoPAPColors.background,
      body: Stack(
        children: [
          // ── Cinematic gradient hero ──────────────────────────────────
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.2),
                  radius: 1.2,
                  colors: [
                    YoPAPColors.gold.withValues(alpha: 0.06),
                    YoPAPColors.background,
                  ],
                ),
              ),
            ),
          ),
          // ── Main content ─────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      // Logo
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [YoPAPColors.gold, YoPAPColors.goldLight],
                        ).createShader(bounds),
                        child: const Text(
                          'YoPAP',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w300,
                            letterSpacing: 4,
                          ),
                        ),
                      ),
                      const Spacer(),
                      // Settings icon
                      IconButton(
                        icon: const Icon(
                          Icons.settings_outlined,
                          color: YoPAPColors.textSecondary,
                        ),
                        onPressed: () => Navigator.of(context)
                            .pushNamed(AppRoutes.settings),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 2),
                // Hero section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    children: [
                      // Camera aperture icon
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: YoPAPColors.gold.withValues(alpha: 0.4),
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.camera_outlined,
                          color: YoPAPColors.gold,
                          size: 44,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'Capture memories,\nnot just photos.',
                        style: YoPAPTextStyles.headlineLarge.copyWith(
                          fontWeight: FontWeight.w300,
                          letterSpacing: 0.5,
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'AI-guided photography that helps you take\nthe perfect shot every time.',
                        style: YoPAPTextStyles.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 36),
                      // Primary CTA
                      YoPAPGoldButton(
                        label: 'Start Photography',
                        icon: Icons.camera_alt_outlined,
                        onPressed: () => Navigator.of(context)
                            .pushNamed(AppRoutes.styleSelection),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 3),
                // Bottom nav options
                Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _BottomLink(
                        label: 'Settings',
                        icon: Icons.settings_outlined,
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.settings),
                      ),
                      const SizedBox(width: 32),
                      Container(
                        width: 1,
                        height: 16,
                        color: YoPAPColors.border,
                      ),
                      const SizedBox(width: 32),
                      _BottomLink(
                        label: 'About',
                        icon: Icons.info_outlined,
                        onTap: () => _showAbout(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: YoPAPColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: YoPAPColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ShaderMask(
              shaderCallback: (b) => const LinearGradient(
                colors: [YoPAPColors.gold, YoPAPColors.goldLight],
              ).createShader(b),
              child: const Text(
                'YoPAP',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 5,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your Personal AI Photographer',
              style: YoPAPTextStyles.bodyMedium,
            ),
            const SizedBox(height: 16),
            Text(
              'Phase 0 — Project Setup\nVersion 1.0.0',
              style: YoPAPTextStyles.caption,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _BottomLink extends StatelessWidget {
  const _BottomLink({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 16, color: YoPAPColors.textMuted),
          const SizedBox(width: 6),
          Text(label, style: YoPAPTextStyles.caption),
        ],
      ),
    );
  }
}
