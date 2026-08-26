import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/yopap_widgets.dart';
import 'features/permission/permission_screen.dart';
import 'features/home/home_screen.dart';
import 'features/style_selection/style_selection_screen.dart';
import 'features/camera/camera_screen.dart';
import 'features/photo_review/photo_review_screen.dart';
import 'features/settings/settings_screen.dart';

/// Named route constants used throughout the app.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String permission = '/permission';
  static const String home = '/home';
  static const String styleSelection = '/style-selection';
  static const String camera = '/camera';
  static const String photoReview = '/photo-review';
  static const String settings = '/settings';
}

/// Root [MaterialApp] widget.
class YoPAPApp extends StatelessWidget {
  const YoPAPApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YoPAP — Your Personal AI Photographer',
      debugShowCheckedModeBanner: false,
      theme: buildYoPAPTheme(),
      initialRoute: AppRoutes.splash,
      routes: {
        AppRoutes.splash: (_) => const SplashScreen(),
        AppRoutes.permission: (_) => const PermissionScreen(),
        AppRoutes.home: (_) => const HomeScreen(),
        AppRoutes.styleSelection: (_) => const StyleSelectionScreen(),
        AppRoutes.camera: (_) => const CameraScreen(),
        AppRoutes.photoReview: (_) => const PhotoReviewScreen(),
        AppRoutes.settings: (_) => const SettingsScreen(),
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 1: Splash
// ---------------------------------------------------------------------------

/// Splash screen — shown for ~2.8 s then navigates to PermissionScreen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2800), _navigate);
  }

  void _navigate() {
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.permission);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YoPAPColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 3),
            // ── Logo ──────────────────────────────────────────────────────
            Column(
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [YoPAPColors.gold, YoPAPColors.goldLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(bounds),
                  child: Text(
                    'YoPAP',
                    style: YoPAPTextStyles.displayLarge.copyWith(
                      color: Colors.white, // masked by ShaderMask
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your Personal AI Photographer',
                  style: YoPAPTextStyles.bodyLarge.copyWith(letterSpacing: 0.5),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            const Spacer(flex: 3),
            // ── Gold loading bar ──────────────────────────────────────────
            const YoPAPGoldProgressBar(width: 200),
            const SizedBox(height: 14),
            Text(
              'LOADING...',
              style: YoPAPTextStyles.caption.copyWith(letterSpacing: 3),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}
