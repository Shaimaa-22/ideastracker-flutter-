import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../view_models/idea_viewmodel.dart';
import '../ideas/view_idea_page.dart';
import '../../utils/app_theme.dart';

class PostsSection extends StatefulWidget {
  final int communityId;

  const PostsSection({super.key, required this.communityId});

  @override
  State<PostsSection> createState() => _PostsSectionState();
}

class _PostsSectionState extends State<PostsSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<IdeaViewModel>(context, listen: false)
          .loadIdeasForCommunity(widget.communityId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<IdeaViewModel>(
      builder: (context, ideaViewModel, child) {
        if (ideaViewModel.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (ideaViewModel.ideas.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 64,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                ),
                const SizedBox(height: AppTheme.spacingMd),
                Text(
                  'No ideas shared in this community yet.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: ideaViewModel.ideas.length,
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          itemBuilder: (context, index) {
            final idea = ideaViewModel.ideas[index];
            return TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.95, end: 1.0),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              builder: (context, scale, child) {
                return Transform.scale(
                  scale: scale,
                  child: Card(
                    margin: const EdgeInsets.symmetric(
                        vertical: AppTheme.spacingSm),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ViewIdeaPage(idea: idea),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(AppTheme.spacingMd),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              idea.text,
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: AppTheme.spacingSm),
                            Text(
                              'By: ${idea.userName ?? 'Unknown User'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              'Shared on: ${idea.createdAt?.toLocal().toString().split('.')[0] ?? 'N/A'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
