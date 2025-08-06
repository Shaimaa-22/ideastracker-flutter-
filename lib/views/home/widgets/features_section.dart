import 'package:flutter/material.dart';
import '../../../utils/app_theme.dart';

class FeaturesSection extends StatelessWidget {
  const FeaturesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;
    final isDesktop = screenWidth > 1024;

    final horizontalPadding = isDesktop
        ? AppTheme.spacing3Xl
        : isTablet
            ? AppTheme.spacingXl
            : AppTheme.spacingLg;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: isDesktop ? AppTheme.spacing3Xl : AppTheme.spacingXl,
      ),
      child: Center(
        child: Container(
          constraints: BoxConstraints(
            maxWidth: isDesktop ? 1200 : double.infinity,
          ),
          child: Column(
            children: [
              _buildSectionHeader(theme, isTablet, isDesktop),

              SizedBox(
                  height: isDesktop ? AppTheme.spacing3Xl : AppTheme.spacingXl),

              _buildFeaturesGrid(theme, screenWidth),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, bool isTablet, bool isDesktop) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: isTablet ? AppTheme.spacingMd : AppTheme.spacingSm,
            vertical: AppTheme.spacingSm,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.secondary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            border: Border.all(
              color: theme.colorScheme.secondary.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.star_rounded,
                size: isTablet ? 16 : 14,
                color: theme.colorScheme.secondary,
              ),
              SizedBox(width: AppTheme.spacingSm),
              Text(
                'Powerful Features',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w600,
                  fontSize: isTablet ? 12 : 10,
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: AppTheme.spacingLg),

        Text(
          'Everything You Need\nTo Bring Ideas to Life',
          textAlign: TextAlign.center,
          style: theme.textTheme.displayMedium?.copyWith(
            fontSize: isDesktop
                ? 36
                : isTablet
                    ? 28
                    : 24,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),

        SizedBox(height: AppTheme.spacingMd),

        Container(
          constraints: BoxConstraints(
            maxWidth: isDesktop ? 600 : double.infinity,
          ),
          child: Text(
            'From voice capture to AI enhancement, our comprehensive toolkit helps you transform thoughts into actionable insights.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: isTablet ? 16 : 14,
              height: 1.5,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturesGrid(ThemeData theme, double screenWidth) {
    final isTablet = screenWidth > 600;
    final isDesktop = screenWidth > 1024;

    final crossAxisCount = isDesktop
        ? 3
        : isTablet
            ? 2
            : 2;
    final childAspectRatio = isDesktop
        ? 1.0
        : isTablet
            ? 0.85
            : 0.8;
    final crossAxisSpacing =
        isDesktop ? AppTheme.spacingXl : AppTheme.spacingMd;
    final mainAxisSpacing = isDesktop ? AppTheme.spacingXl : AppTheme.spacingMd;

    final features = [
      _FeatureData(
        icon: Icons.mic_rounded,
        title: 'Voice Capture',
        description: isDesktop
            ? 'Record your thoughts instantly with high-quality voice capture and automatic transcription.'
            : isTablet
                ? 'Record thoughts with voice capture and transcription.'
                : 'Voice recording & transcription',
        color: theme.colorScheme.primary,
      ),
      _FeatureData(
        icon: Icons.account_tree_rounded,
        title: 'Mind Mapping',
        description: isDesktop
            ? 'Visualize connections between ideas with interactive mind maps and flowcharts.'
            : isTablet
                ? 'Create interactive mind maps and flowcharts.'
                : 'Interactive mind maps',
        color: theme.colorScheme.secondary,
      ),
      _FeatureData(
        icon: Icons.auto_awesome_rounded,
        title: 'AI Enhancement',
        description: isDesktop
            ? 'Enhance your ideas with AI-powered suggestions, improvements, and insights.'
            : isTablet
                ? 'AI-powered suggestions and improvements.'
                : 'AI-powered insights',
        color: theme.colorScheme.tertiary,
      ),
      _FeatureData(
        icon: Icons.people_rounded,
        title: 'Collaboration',
        description: isDesktop
            ? 'Share and collaborate on ideas with team members in real-time.'
            : isTablet
                ? 'Real-time collaboration with team members.'
                : 'Team collaboration',
        color: Colors.green,
      ),
      _FeatureData(
        icon: Icons.cloud_sync_rounded,
        title: 'Cloud Sync',
        description: isDesktop
            ? 'Access your ideas anywhere with secure cloud synchronization.'
            : isTablet
                ? 'Secure cloud sync across all devices.'
                : 'Cloud synchronization',
        color: Colors.orange,
      ),
      _FeatureData(
        icon: Icons.analytics_rounded,
        title: 'Analytics',
        description: isDesktop
            ? 'Track your creative progress with detailed analytics and insights.'
            : isTablet
                ? 'Track progress with detailed analytics.'
                : 'Progress analytics',
        color: Colors.purple,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: childAspectRatio,
        crossAxisSpacing: crossAxisSpacing,
        mainAxisSpacing: mainAxisSpacing,
      ),
      itemCount: features.length,
      itemBuilder: (context, index) {
        return _buildFeatureCard(features[index], theme, screenWidth);
      },
    );
  }

  Widget _buildFeatureCard(
      _FeatureData feature, ThemeData theme, double screenWidth) {
    final isTablet = screenWidth > 600;
    final isDesktop = screenWidth > 1024;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(
          isDesktop
              ? AppTheme.spacingXl
              : isTablet
                  ? AppTheme.spacingLg
                  : AppTheme.spacingMd,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(
                isDesktop
                    ? AppTheme.spacingMd
                    : isTablet
                        ? AppTheme.spacingSm
                        : 8,
              ),
              decoration: BoxDecoration(
                color: feature.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Icon(
                feature.icon,
                color: feature.color,
                size: isDesktop
                    ? 28
                    : isTablet
                        ? 24
                        : 20,
              ),
            ),

            SizedBox(
                height: isDesktop ? AppTheme.spacingLg : AppTheme.spacingMd),

            Flexible(
              child: Text(
                feature.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: isDesktop
                      ? 18
                      : isTablet
                          ? 16
                          : 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            SizedBox(height: AppTheme.spacingSm),

            Expanded(
              child: Text(
                feature.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  fontSize: isDesktop
                      ? 14
                      : isTablet
                          ? 13
                          : 11,
                  height: 1.4,
                ),
                maxLines: isDesktop
                    ? 3
                    : isTablet
                        ? 2
                        : 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            if (isDesktop || isTablet) ...[
              SizedBox(height: AppTheme.spacingSm),
              Row(
                children: [
                  Text(
                    'Learn more',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: feature.color,
                      fontWeight: FontWeight.w600,
                      fontSize: isTablet ? 12 : 11,
                    ),
                  ),
                  SizedBox(width: AppTheme.spacingSm),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: feature.color,
                    size: isTablet ? 16 : 14,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeatureData {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  const _FeatureData({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });
}
