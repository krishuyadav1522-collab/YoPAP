import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/yopap_widgets.dart';
import '../../app.dart';

/// Photography style data model.
class PhotoStyle {
  const PhotoStyle({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
}

const List<PhotoStyle> _kStyles = [
  PhotoStyle(
    id: 'natural',
    title: 'Natural',
    subtitle: 'Clean and authentic look',
    icon: Icons.wb_sunny_outlined,
  ),
  PhotoStyle(
    id: 'cinematic',
    title: 'Cinematic',
    subtitle: 'Dramatic and movie feel',
    icon: Icons.movie_outlined,
  ),
  PhotoStyle(
    id: 'portrait',
    title: 'Portrait',
    subtitle: 'Perfect for people',
    icon: Icons.person_outline,
  ),
  PhotoStyle(
    id: 'landscape',
    title: 'Landscape',
    subtitle: 'Scenic and wide shots',
    icon: Icons.landscape_outlined,
  ),
  PhotoStyle(
    id: 'travel',
    title: 'Travel',
    subtitle: 'Vibrant and adventurous',
    icon: Icons.explore_outlined,
  ),
];

/// Screen 4 — Style Selection.
///
/// Lets the user pick a photography style before entering the camera.
/// State is held locally; in later phases this will be passed via a
/// Riverpod provider.
class StyleSelectionScreen extends StatefulWidget {
  const StyleSelectionScreen({super.key});

  @override
  State<StyleSelectionScreen> createState() => _StyleSelectionScreenState();
}

class _StyleSelectionScreenState extends State<StyleSelectionScreen> {
  String _selectedId = 'natural';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YoPAPColors.background,
      appBar: const YoPAPAppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Text('Choose Style', style: YoPAPTextStyles.headlineLarge),
              const SizedBox(height: 8),
              Text(
                'AI guidance adapts to the style you select.',
                style: YoPAPTextStyles.bodyLarge,
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView.separated(
                  itemCount: _kStyles.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final s = _kStyles[i];
                    return StyleTile(
                      title: s.title,
                      subtitle: s.subtitle,
                      icon: s.icon,
                      selected: _selectedId == s.id,
                      onTap: () => setState(() => _selectedId = s.id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              YoPAPGoldButton(
                label: 'Continue',
                icon: Icons.arrow_forward,
                onPressed: () => Navigator.of(context).pushNamed(
                  AppRoutes.camera,
                  arguments: _selectedId,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
