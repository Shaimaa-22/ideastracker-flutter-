import 'package:flutter/material.dart';
import '../../../utils/app_theme.dart';

class Footer extends StatelessWidget {
  const Footer({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget buildSocialLinks(ThemeData theme) {
      final socialIcons = [
        Icons.facebook,
        Icons.email,
        Icons.link,
      ];

      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: socialIcons
            .map((icon) => Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingSm),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(
                        color: theme.colorScheme.outline.withValues(alpha: 0.2),
                      ),
                    ),
                    child: IconButton(
                      icon: Icon(
                        icon,
                        size: 18,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                      onPressed: () {},
                    ),
                  ),
                ))
            .toList(),
      );
    }

    Widget buildCopyright(ThemeData theme) {
      return Text(
        '© 2025 IdeasTracker. All rights reserved.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppTheme.spacingXl),
      child: Column(
        children: [
          buildSocialLinks(theme),
          const SizedBox(height: AppTheme.spacingXl),
          const Divider(),
          const SizedBox(height: AppTheme.spacingLg),
          Center(child: buildCopyright(theme)),
        ],
      ),
    );
  }
}
