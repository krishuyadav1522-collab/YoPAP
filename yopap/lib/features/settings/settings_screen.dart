import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/yopap_widgets.dart';

/// Screen 7 — Settings Screen.
///
/// Grouped settings rows covering Voice, Camera, Language, and About.
/// Toggles and taps are locally interactive in Phase 1.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _voiceEnabled = true;
  String _preferredCamera = 'Rear';
  String _imageQuality = 'High';
  String _language = 'English';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YoPAPColors.background,
      appBar: const YoPAPAppBar(title: 'Settings'),
      body: ListView(
        children: [
          // ── VOICE ─────────────────────────────────────────────────────
          const SectionHeader(title: 'Voice'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: YoPAPColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: YoPAPColors.border),
            ),
            child: SettingsRow(
              title: 'Enable Voice Guidance',
              subtitle:
                  _voiceEnabled ? 'AI will speak instructions' : 'Voice off',
              trailing: Switch.adaptive(
                value: _voiceEnabled,
                onChanged: (v) => setState(() => _voiceEnabled = v),
                activeThumbColor: YoPAPColors.gold,
              ),
            ),
          ),

          // ── CAMERA ────────────────────────────────────────────────────
          const SectionHeader(title: 'Camera'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: YoPAPColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: YoPAPColors.border),
            ),
            child: Column(
              children: [
                SettingsRow(
                  title: 'Preferred Camera',
                  subtitle: _preferredCamera,
                  onTap: () => _pickOption(
                    title: 'Preferred Camera',
                    options: ['Rear', 'Front'],
                    current: _preferredCamera,
                    onSelected: (v) =>
                        setState(() => _preferredCamera = v),
                  ),
                ),
                Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: YoPAPColors.border),
                SettingsRow(
                  title: 'Image Quality',
                  subtitle: _imageQuality,
                  onTap: () => _pickOption(
                    title: 'Image Quality',
                    options: ['High', 'Medium', 'Low'],
                    current: _imageQuality,
                    onSelected: (v) => setState(() => _imageQuality = v),
                  ),
                ),
              ],
            ),
          ),

          // ── LANGUAGE ─────────────────────────────────────────────────
          const SectionHeader(title: 'Language'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: YoPAPColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: YoPAPColors.border),
            ),
            child: SettingsRow(
              title: 'Language',
              subtitle: _language,
              onTap: () => _pickOption(
                title: 'Language',
                options: ['English', 'Hindi', 'Spanish', 'French', 'German'],
                current: _language,
                onSelected: (v) => setState(() => _language = v),
              ),
            ),
          ),

          // ── ABOUT ─────────────────────────────────────────────────────
          const SectionHeader(title: 'About'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: YoPAPColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: YoPAPColors.border),
            ),
            child: Column(
              children: [
                SettingsRow(
                  title: 'About YoPAP',
                  onTap: () => _showInfo(
                    context,
                    'About YoPAP',
                    'YoPAP — Your Personal AI Photographer.\n\n'
                        'An AI-guided photography assistant designed to help you '
                        'capture perfect shots every time.',
                  ),
                ),
                Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: YoPAPColors.border),
                SettingsRow(
                  title: 'Privacy Policy',
                  onTap: () => _showInfo(context, 'Privacy Policy',
                      'Privacy Policy content will be available in a future release.'),
                ),
                Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: YoPAPColors.border),
                SettingsRow(
                  title: 'Terms of Use',
                  onTap: () => _showInfo(context, 'Terms of Use',
                      'Terms of Use content will be available in a future release.'),
                ),
                Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: YoPAPColors.border),
                SettingsRow(
                  title: 'Version',
                  trailing: Text(
                    '1.0.0',
                    style: YoPAPTextStyles.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ── Helper dialogs ────────────────────────────────────────────────────────

  void _pickOption({
    required String title,
    required List<String> options,
    required String current,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: YoPAPColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: YoPAPColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(title, style: YoPAPTextStyles.headlineMedium),
          ),
          ...options.map(
            (o) => ListTile(
              title: Text(
                o,
                style: YoPAPTextStyles.titleMedium.copyWith(
                  color: o == current
                      ? YoPAPColors.gold
                      : YoPAPColors.textPrimary,
                ),
              ),
              trailing: o == current
                  ? const Icon(Icons.check, color: YoPAPColors.gold)
                  : null,
              onTap: () {
                onSelected(o);
                Navigator.pop(context);
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showInfo(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: YoPAPColors.surface,
        title: Text(title, style: YoPAPTextStyles.headlineMedium),
        content: Text(body, style: YoPAPTextStyles.bodyLarge),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close',
                style: YoPAPTextStyles.labelGold.copyWith(fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
