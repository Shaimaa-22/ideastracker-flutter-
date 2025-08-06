import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../view_models/community_view_model.dart';
import '../../utils/app_theme.dart';

class RequestsSection extends StatelessWidget {
  final int communityId;
  final bool isLeader;

  const RequestsSection(
      {super.key, required this.communityId, required this.isLeader});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!isLeader) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline,
              size: 64,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              "You do not have permission to view requests.",
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Consumer<CommunityViewModel>(
      builder: (context, viewModel, child) {
        if (viewModel.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final requests = viewModel.pendingRequests
            .where((request) => request['community_id'] == communityId)
            .toList();

        if (requests.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 64,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                ),
                const SizedBox(height: AppTheme.spacingMd),
                Text(
                  "No pending requests yet.",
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
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];

            return Card(
              margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.orange.withValues(alpha: 0.1),
                  child: Text(
                    (request['user_name'] as String).isNotEmpty
                        ? (request['user_name'] as String)[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  request['user_name'] ?? 'Unknown User',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  "Requested to join ${_formatDate(DateTime.parse(request['joined_at']))}",
                  style: theme.textTheme.bodySmall,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check_circle, color: Colors.green),
                      onPressed: () {
                        viewModel.updateMemberStatus(request['id'], 'accepted');
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${request['user_name']} accepted!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                      tooltip: 'Accept Request',
                    ),
                    IconButton(
                      icon: const Icon(Icons.cancel, color: Colors.red),
                      onPressed: () {
                        viewModel.updateMemberStatus(request['id'], 'rejected');
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${request['user_name']} rejected!'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      },
                      tooltip: 'Reject Request',
                    ),
                  ],
                ),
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
