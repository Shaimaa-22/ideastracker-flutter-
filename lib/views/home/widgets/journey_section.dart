import 'package:flutter/material.dart';
import '../../../utils/app_theme.dart';

class JourneySection extends StatelessWidget {
  final String? selectedStep;
  final void Function(String step) onStepSelected;

  const JourneySection({
    super.key,
    required this.selectedStep,
    required this.onStepSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Text(
          'Your Idea Journey',
          style: theme.textTheme.displayMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppTheme.spacingMd),
        SizedBox(
          width: 600,
          child: Text(
            'Follow the path from concept to collaboration',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.textTheme.bodyMedium?.color,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: AppTheme.spacing2Xl),
        _buildJourneyStep(
          context,
          step: 1,
          title: 'Capture',
          description:
              'Record your thoughts in English or Arabic using voice input',
          icon: Icons.mic,
          isActive: selectedStep == 'capture',
          details: '''
• Voice recording in multiple languages
• Automatic transcription to text
• Tagging and categorization
• Cloud synchronization
''',
        ),
        _buildConnector(theme),
        _buildJourneyStep(
          context,
          step: 2,
          title: 'Visualize',
          description: 'Transform your ideas into structured mind maps',
          icon: Icons.account_tree,
          isActive: selectedStep == 'visualize',
          details: '''
• Drag-and-drop mind mapping
• Customizable nodes and connections
• Multiple layout options
• Export as image or PDF
''',
        ),
        _buildConnector(theme),
        _buildJourneyStep(
          context,
          step: 3,
          title: 'Enhance',
          description: 'Let AI help refine and expand your ideas',
          icon: Icons.auto_awesome,
          isActive: selectedStep == 'enhance',
          details: '''
• AI-powered suggestions
• Related concepts and connections
• Grammar and style improvements
• Idea validation scoring
''',
        ),
        _buildConnector(theme),
        _buildJourneyStep(
          context,
          step: 4,
          title: 'Share',
          description: 'Collaborate with others in topic-based communities',
          icon: Icons.people,
          isActive: selectedStep == 'share',
          details: '''
• Private and public sharing
• Real-time collaboration
• Commenting and feedback
• Version history
''',
        ),
      ],
    );
  }

  Widget _buildJourneyStep(
    BuildContext context, {
    required int step,
    required String title,
    required String description,
    required IconData icon,
    required bool isActive,
    required String details,
  }) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => onStepSelected(title.toLowerCase()),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          margin: const EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(
              color: isActive ? theme.colorScheme.primary : theme.dividerColor,
              width: isActive ? 2 : 1,
            ),
            boxShadow: [
              if (isActive)
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.8),
                  blurRadius: 20,
                  spreadRadius: 2,
                )
              else
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.primary.withValues(alpha: 0.8),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    step.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingLg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    Text(
                      description,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                icon: Icon(icon, size: 20),
                label: const Text('Learn More'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isActive
                      ? theme.colorScheme.primary.withValues(alpha: 0.1)
                      : theme.colorScheme.primary.withValues(alpha: 0.05),
                  foregroundColor: theme.colorScheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                        AppTheme.radiusXl),
                  ),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingMd,
                      vertical: AppTheme.spacingSm),
                  side: BorderSide(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                onPressed: () {
                  _showStepDetails(context, title, description, details, icon);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStepDetails(BuildContext context, String title, String description,
      String details, IconData icon) {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusLg)),
          color: theme.cardColor,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 32, color: theme.colorScheme.primary),
                  const SizedBox(width: AppTheme.spacingMd),
                  Text(
                    title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                description,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: AppTheme.spacingLg),
              Text(
                'Key Features:',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Text(
                details,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: AppTheme.spacingXl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        vertical: AppTheme.spacingMd),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                  ),
                  child: const Text('Got it!'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConnector(ThemeData theme) {
    return Container(
      width: 2,
      height: 48,
      margin: const EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.8),
            theme.colorScheme.primary,
            theme.colorScheme.primary.withValues(alpha: 0.8),
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}
