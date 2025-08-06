import 'package:flutter/material.dart';
import '../../../utils/app_theme.dart';

class AppPreview extends StatefulWidget {
  const AppPreview({super.key});

  @override
  State<AppPreview> createState() => _AppPreviewState();
}

class _AppPreviewState extends State<AppPreview> with TickerProviderStateMixin {
  late AnimationController _floatingController;
  late AnimationController _pulseController;
  late Animation<double> _floatingAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    _floatingController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    _floatingAnimation = Tween<double>(
      begin: -3,
      end: 3,
    ).animate(CurvedAnimation(
      parent: _floatingController,
      curve: Curves.easeInOut,
    ));

    _pulseAnimation = Tween<double>(
      begin: 0.9,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _floatingController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 768;
    final isDesktop = screenWidth > 1024;

    return Container(
      constraints: BoxConstraints(
        maxWidth: isDesktop ? 300 : (isTablet ? 260 : 220),
        maxHeight: isDesktop ? 380 : (isTablet ? 340 : 300),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _buildPhoneContainer(theme, isDesktop, isTablet),

          _buildFloatingElements(theme, isDesktop, isTablet),
        ],
      ),
    );
  }

  Widget _buildPhoneContainer(ThemeData theme, bool isDesktop, bool isTablet) {
    final containerWidth = isDesktop ? 260.0 : (isTablet ? 220.0 : 180.0);
    final containerHeight = isDesktop ? 340.0 : (isTablet ? 300.0 : 260.0);

    return Center(
      child: Container(
        width: containerWidth,
        height: containerHeight,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius:
              BorderRadius.circular(AppTheme.radius2Xl),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.shadow.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius:
              BorderRadius.circular(AppTheme.radius2Xl),
          child: Column(
            children: [
              _buildStatusBar(theme, isDesktop, isTablet),

              Expanded(
                child: _buildContentArea(theme, isDesktop, isTablet),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBar(ThemeData theme, bool isDesktop, bool isTablet) {
    return Container(
      height: isDesktop ? 20 : 16,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(3, (index) {
                return Container(
                  width: isDesktop ? 6 : 4,
                  height: isDesktop ? 6 : 4,
                  decoration: BoxDecoration(
                    color: [Colors.red, Colors.orange, Colors.green][index],
                    shape: BoxShape.circle,
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContentArea(ThemeData theme, bool isDesktop, bool isTablet) {
    return Container(
      padding:
          EdgeInsets.all(isDesktop ? AppTheme.spacingMd : AppTheme.spacingSm),
      child: Column(
        children: [
          Expanded(
            child: _buildFeatureItems(theme, isDesktop, isTablet),
          ),

          _buildBottomStats(theme, isDesktop, isTablet),
        ],
      ),
    );
  }

  Widget _buildFeatureItems(ThemeData theme, bool isDesktop, bool isTablet) {
    final features = [
      {
        'icon': Icons.mic,
        'title': 'Voice Capture',
        'color': theme.colorScheme.primary,
      },
      {
        'icon': Icons.psychology,
        'title': 'Mind Mapping',
        'color': theme.colorScheme.secondary,
      },
      {
        'icon': Icons.auto_awesome,
        'title': 'AI Enhancement',
        'color': theme.colorScheme.tertiary,
      },
    ];

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: features.length,
      itemBuilder: (context, index) {
        final feature = features[index];
        return Container(
          margin: EdgeInsets.only(
            bottom: index < features.length - 1 ? AppTheme.spacingSm : 0,
          ),
          padding: EdgeInsets.all(isDesktop ? AppTheme.spacingSm : 6),
          decoration: BoxDecoration(
            color: (feature['color'] as Color).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            border: Border.all(
              color: (feature['color'] as Color).withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(isDesktop ? 6 : 4),
                decoration: BoxDecoration(
                  color: feature['color'] as Color,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(
                  feature['icon'] as IconData,
                  color: Colors.white,
                  size: isDesktop ? 14 : 12,
                ),
              ),
              SizedBox(width: AppTheme.spacingSm),
              Expanded(
                child: Text(
                  feature['title'] as String,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: isDesktop ? 12 : 10,
                    color: theme.colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomStats(ThemeData theme, bool isDesktop, bool isTablet) {
    return Container(
      padding: EdgeInsets.all(isDesktop ? AppTheme.spacingSm : 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: Row(
        children: [
          Icon(
            Icons.trending_up,
            color: theme.colorScheme.primary,
            size: isDesktop ? 16 : 14,
          ),
          SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Ideas Created',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: isDesktop ? 10 : 8,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingElements(
      ThemeData theme, bool isDesktop, bool isTablet) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: isDesktop ? 40 : 30,
          right: isDesktop ? -15 : -10,
          child: AnimatedBuilder(
            animation: _floatingAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, _floatingAnimation.value),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? AppTheme.spacingSm : 6,
                    vertical: isDesktop ? 4 : 3,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(alpha: 0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add,
                        color: Colors.white,
                        size: isDesktop ? 12 : 10,
                      ),
                      SizedBox(width: 2),
                      Text(
                        'New Idea',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isDesktop ? 10 : 8,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        Positioned(
          bottom: isDesktop ? 60 : 50,
          left: isDesktop ? -15 : -10,
          child: AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  padding: EdgeInsets.all(isDesktop ? 6 : 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.tertiary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color:
                            theme.colorScheme.tertiary.withValues(alpha: 0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                    size: isDesktop ? 12 : 10,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
