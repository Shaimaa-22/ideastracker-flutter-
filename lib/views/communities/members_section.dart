import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../view_models/community_view_model.dart';
import '../../utils/app_theme.dart';

class MembersSection extends StatelessWidget {
  final int communityId;

  const MembersSection({super.key, required this.communityId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<CommunityViewModel>(
      builder: (context, viewModel, child) {
        if (viewModel.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final members = viewModel.currentCommunityMembers
            .where((member) => member['community_id'] == communityId)
            .toList();

        if (members.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.people_outline,
                  size: 64,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                ),
                const SizedBox(height: AppTheme.spacingMd),
                Text(
                  "No members yet.",
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          itemCount: members.length,
          itemBuilder: (context, index) {
            final member = members[index];
            final isLeader = member['user_id'] == viewModel.currentUserId;

            return Card(
              margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.1),
                  child: Text(
                    (member['user_name'] as String).isNotEmpty
                        ? (member['user_name'] as String)[0].toUpperCase()
                        : 'U',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  member['user_name'] ?? 'Unknown User',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Status: ${member['status']}"),
                    Text(
                      "Joined: ${_formatDate(DateTime.parse(member['joined_at']))}",
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                trailing: isLeader
                    ? Chip(
                        label: const Text('You'),
                        backgroundColor:
                            theme.colorScheme.primary.withValues(alpha: 0.1),
                        labelStyle: TextStyle(color: theme.colorScheme.primary),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusSm)),
                      )
                    : null,
              ),
            );
          },
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}
