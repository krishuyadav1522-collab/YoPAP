import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/yopap_widgets.dart';
import '../../app.dart';

/// Screen 2 — Permission Screen.
///
/// Requests camera and photo library access. For Phase 1 this is UI-only;
/// actual platform permission requests belong to a later phase.
class PermissionScreen extends StatelessWidget {
  const PermissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YoPAPColors.background,
      appBar: YoPAPAppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 24),
                // ── Camera + shield illustration ────────────────────────
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: YoPAPColors.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: YoPAPColors.gold.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(
                        Icons.camera_alt_outlined,
                        color: YoPAPColors.gold,
                        size: 52,
                      ),
                      Positioned(
                        bottom: 18,
                        right: 18,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: YoPAPColors.background,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.shield_outlined,
                            color: YoPAPColors.gold,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                // ── Title ───────────────────────────────────────────────
                Text(
                  'Camera Access',
                  style: YoPAPTextStyles.headlineLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'YoPAP needs access to your camera and photo library '
                  'to capture and save your AI-guided photos.',
                  style: YoPAPTextStyles.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                // ── Permission cards ─────────────────────────────────────
                const PermissionCard(
                  icon: Icons.camera_alt,
                  title: 'Camera',
                  subtitle: 'Required to take photos',
                ),
                const SizedBox(height: 12),
                const PermissionCard(
                  icon: Icons.photo_library_outlined,
                  title: 'Photos',
                  subtitle: 'Required to save photos',
                ),
                const SizedBox(height: 40),
                // ── Actions ──────────────────────────────────────────────
                YoPAPGoldButton(
                  label: 'Allow Permissions',
                  icon: Icons.check_circle_outline,
                  onPressed: () => Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.home),
                ),
                const SizedBox(height: 12),
                YoPAPTextButton(
                  label: 'Not Now',
                  onPressed: () => Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.home),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
