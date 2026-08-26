import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Gold-accented primary action button used across all YoPAP screens.
class YoPAPGoldButton extends StatelessWidget {
  const YoPAPGoldButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final button = ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: YoPAPColors.gold,
        foregroundColor: Colors.black,
        disabledBackgroundColor: YoPAPColors.goldDark.withValues(alpha: 0.4),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
      child: Row(
        mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20),
            const SizedBox(width: 10),
          ],
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Subtle text-only action (e.g. "Not Now").
class YoPAPTextButton extends StatelessWidget {
  const YoPAPTextButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      child: Text(
        label,
        style: YoPAPTextStyles.bodyMedium.copyWith(
          color: YoPAPColors.textMuted,
          decoration: TextDecoration.underline,
          decorationColor: YoPAPColors.textMuted,
        ),
      ),
    );
  }
}

/// Standard YoPAP back arrow appbar with dark background.
class YoPAPAppBar extends StatelessWidget implements PreferredSizeWidget {
  const YoPAPAppBar({
    super.key,
    this.title,
    this.actions,
    this.leading,
  });

  final String? title;
  final List<Widget>? actions;
  final Widget? leading;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: YoPAPColors.background,
      foregroundColor: YoPAPColors.textPrimary,
      elevation: 0,
      centerTitle: true,
      leading: leading ??
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
      title: title != null
          ? Text(title!, style: YoPAPTextStyles.headlineMedium)
          : null,
      actions: actions,
    );
  }
}

/// Thin gold horizontal progress bar used on the splash screen.
class YoPAPGoldProgressBar extends StatelessWidget {
  const YoPAPGoldProgressBar({super.key, this.width = 200});
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: const LinearProgressIndicator(
          backgroundColor: Color(0xFF2A2A38),
          valueColor: AlwaysStoppedAnimation<Color>(YoPAPColors.gold),
        ),
      ),
    );
  }
}

/// A labelled permission card (camera / photos).
class PermissionCard extends StatelessWidget {
  const PermissionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: YoPAPColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: YoPAPColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: YoPAPColors.gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: YoPAPColors.gold, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: YoPAPTextStyles.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: YoPAPTextStyles.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A selectable style tile for the Style Selection screen.
class StyleTile extends StatelessWidget {
  const StyleTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? YoPAPColors.gold.withValues(alpha: 0.10)
              : YoPAPColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? YoPAPColors.gold : YoPAPColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected ? YoPAPColors.gold : YoPAPColors.textSecondary,
              size: 22,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: YoPAPTextStyles.titleMedium.copyWith(
                      color: selected
                          ? YoPAPColors.gold
                          : YoPAPColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: YoPAPTextStyles.bodyMedium),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle, color: YoPAPColors.gold, size: 20),
          ],
        ),
      ),
    );
  }
}

/// AI status badge (Lighting / Stability / Composition).
class AIStatusBadge extends StatelessWidget {
  const AIStatusBadge({
    super.key,
    required this.label,
    required this.status,
  });

  final String label;
  final AIStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      AIStatus.good => YoPAPColors.success,
      AIStatus.warning => YoPAPColors.warning,
      AIStatus.poor => YoPAPColors.error,
    };
    final icon = switch (status) {
      AIStatus.good => Icons.check_circle,
      AIStatus.warning => Icons.warning_amber,
      AIStatus.poor => Icons.cancel,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

enum AIStatus { good, warning, poor }

/// A settings list row.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: YoPAPTextStyles.titleMedium),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: YoPAPTextStyles.bodyMedium),
                  ],
                ],
              ),
            ),
            trailing ??
                Icon(
                  Icons.chevron_right,
                  color: YoPAPColors.textMuted,
                  size: 20,
                ),
          ],
        ),
      ),
    );
  }
}

/// Section header for settings / grouped content.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: YoPAPTextStyles.labelGold,
      ),
    );
  }
}
