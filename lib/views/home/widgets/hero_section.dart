import 'package:flutter/material.dart';
import '../../../utils/app_theme.dart';
import 'app_preview.dart';

class HeroSection extends StatelessWidget {
  final VoidCallback onGetStartedPressed;

  const HeroSection({
    super.key,
    required this.onGetStartedPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final isTablet = screenWidth > 768;
    final isDesktop = screenWidth > 1024;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: isDesktop ? 600 : (isTablet ? 500 : 400),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop
            ? AppTheme.spacing3Xl
            : isTablet
                ? AppTheme.spacingXl
                : AppTheme.spacingLg,
        vertical: isDesktop ? AppTheme.spacing3Xl : AppTheme.spacingXl,
      ),
      child: isDesktop
          ? _buildDesktopLayout(theme, screenSize)
          : _buildMobileLayout(theme, screenSize),
    );
  }

  Widget _buildDesktopLayout(ThemeData theme, Size screenSize) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: _buildContent(theme, screenSize, true),
        ),
        SizedBox(width: AppTheme.spacing3Xl),
        Expanded(
          flex: 2,
          child: const Center(child: AppPreview()),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(ThemeData theme, Size screenSize) {
    return Column(
      children: [
        _buildContent(theme, screenSize, false),
        SizedBox(height: AppTheme.spacing2Xl),
        const AppPreview(),
      ],
    );
  }

  Widget _buildContent(ThemeData theme, Size screenSize, bool isDesktop) {
    final isTablet = screenSize.width > 768;

    return Column(
      crossAxisAlignment:
          isDesktop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        _buildHeadlineAndSubtitle(theme, isDesktop, isTablet),
        SizedBox(height: AppTheme.spacingLg),
        _buildActionButtons(theme, isDesktop, isTablet),
      ],
    );
  }

  Widget _buildHeadlineAndSubtitle(
      ThemeData theme, bool isDesktop, bool isTablet) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? AppTheme.spacingLg : AppTheme.spacingMd,
        vertical: isDesktop ? AppTheme.spacingMd : AppTheme.spacingSm,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.1),
            theme.colorScheme.secondary.withValues(alpha: 0.1),
          ],
        ),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.2),
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment:
            isDesktop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Text(
            'Transform Your Ideas\nInto Reality',
            textAlign: isDesktop ? TextAlign.start : TextAlign.center,
            style: theme.textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: isDesktop ? 48 : (isTablet ? 36 : 28),
              height: 1.1,
              color: theme.colorScheme.onSurface,
            ),
          ),
          SizedBox(height: AppTheme.spacingLg),
          Container(
            constraints: BoxConstraints(
              maxWidth: isDesktop ? 500 : double.infinity,
            ),
            child: Text(
              'Capture, enhance, and collaborate on your ideas with our AI-powered platform. From voice notes to mind maps, turn your thoughts into actionable insights.',
              textAlign: isDesktop ? TextAlign.start : TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: isDesktop ? 18 : (isTablet ? 16 : 14),
                height: 1.6,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(ThemeData theme, bool isDesktop, bool isTablet) {
    return Wrap(
      spacing: AppTheme.spacingMd,
      runSpacing: AppTheme.spacingMd,
      alignment: isDesktop ? WrapAlignment.start : WrapAlignment.center,
      children: [
        ElevatedButton.icon(
          onPressed: onGetStartedPressed,
          icon: Icon(
            Icons.rocket_launch_rounded,
            size: isDesktop ? 20 : 18,
          ),
          label: Text(
            'Start Creating',
            style: TextStyle(
              fontSize: isDesktop ? 16 : (isTablet ? 15 : 14),
              fontWeight: FontWeight.w600,
            ),
          ),
          style: ElevatedButton.styleFrom(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? AppTheme.spacingXl : AppTheme.spacingLg,
              vertical: isDesktop ? AppTheme.spacingLg : AppTheme.spacingMd,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
          ),
        ),
      ],
    );
  }
}
