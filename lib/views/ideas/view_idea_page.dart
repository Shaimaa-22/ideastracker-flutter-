import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/idea.dart';
import '../../view_models/comment_viewmodel.dart';
import '../../utils/app_theme.dart';

class ViewIdeaPage extends StatefulWidget {
  final Idea idea;

  const ViewIdeaPage({super.key, required this.idea});

  @override
  State<ViewIdeaPage> createState() => _ViewIdeaPageState();
}

class _ViewIdeaPageState extends State<ViewIdeaPage>
    with TickerProviderStateMixin {
  AnimationController? _newCommentAnimationController;
  Animation<double>? _newCommentAnimation;
  final Set<int> _newCommentIds = {};

  @override
  void initState() {
    super.initState();

    // Initialize animation controller
    _newCommentAnimationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _newCommentAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _newCommentAnimationController!,
      curve: Curves.easeOut,
    ));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final commentViewModel =
          Provider.of<CommentViewModel>(context, listen: false);
      commentViewModel
          .loadComments(widget.idea.serverId ?? widget.idea.id ?? 0);
    });
  }

  @override
  void dispose() {
    _newCommentAnimationController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userName = widget.idea.userName ?? 'Unknown User';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Idea Details'),
        elevation: 0,
        actions: [
          Consumer<CommentViewModel>(
            builder: (context, commentViewModel, child) {
              final comments = commentViewModel.getCommentsForIdea(
                  widget.idea.serverId ?? widget.idea.id ?? 0);
              return Container(
                margin: const EdgeInsets.only(right: AppTheme.spacingMd),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingSm,
                  vertical: AppTheme.spacingXs,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.comment,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppTheme.spacingXs),
                    Text(
                      '${comments.length}',
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            margin: const EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor:
                          theme.colorScheme.primary.withValues(alpha: 0.1),
                      radius: 24,
                      child: Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _formatDate(widget.idea.createdAt),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingSm,
                          vertical: AppTheme.spacingXs),
                      decoration: BoxDecoration(
                        color: widget.idea.isSynced
                            ? Colors.green.withValues(alpha: 0.1)
                            : Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.idea.isSynced
                                ? Icons.cloud_done
                                : Icons.cloud_off,
                            size: 12,
                            color: widget.idea.isSynced
                                ? Colors.green
                                : Colors.orange,
                          ),
                          const SizedBox(width: AppTheme.spacingXs),
                          Text(
                            widget.idea.isSynced ? 'Synced' : 'Local',
                            style: TextStyle(
                              fontSize: 10,
                              color: widget.idea.isSynced
                                  ? Colors.green
                                  : Colors.orange,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingMd),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTheme.spacingMd),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Text(
                    widget.idea.text,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.spacingSm),
                if (widget.idea.sharedCommunityIds != null &&
                    widget.idea.sharedCommunityIds!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingMd,
                        vertical: AppTheme.spacingSm),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.groups,
                          size: 16,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: AppTheme.spacingXs),
                        Text(
                          'Shared in ${widget.idea.sharedCommunityIds!.length} communities',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.secondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMd),
            child: Row(
              children: [
                Icon(
                  Icons.comment_outlined,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: AppTheme.spacingSm),
                Text(
                  'Comments',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSm),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withValues(alpha: 0.5),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.spacingXs),
                Text(
                  'Live',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spacingSm),
          Expanded(
            child: Consumer<CommentViewModel>(
              builder: (context, commentViewModel, child) {
                final comments = commentViewModel.getCommentsForIdea(
                    widget.idea.serverId ?? widget.idea.id ?? 0);

                if (commentViewModel.isLoading && comments.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (comments.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: AppTheme.spacingMd),
                        Text(
                          'No comments yet.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(height: AppTheme.spacingSm),
                        Text(
                          'Be the first to comment!',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingMd),
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    final comment = comments[index];
                    final commentUserName =
                        comment['user_name'] ?? 'Unknown User';
                    final commentId = comment['id'] as int;
                    final isNewComment = _newCommentIds.contains(commentId);

                    return AnimatedBuilder(
                      animation: _newCommentAnimation ??
                          const AlwaysStoppedAnimation(0.0),
                      builder: (context, child) {
                        final animationValue =
                            _newCommentAnimation?.value ?? 0.0;

                        return Container(
                          margin:
                              const EdgeInsets.only(bottom: AppTheme.spacingMd),
                          padding: const EdgeInsets.all(AppTheme.spacingMd),
                          decoration: BoxDecoration(
                            color: isNewComment
                                ? theme.colorScheme.primary
                                    .withValues(alpha: 0.1 * animationValue)
                                : theme.cardColor,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMd),
                            border: Border.all(
                              color: isNewComment
                                  ? theme.colorScheme.primary
                                      .withValues(alpha: 0.3 * animationValue)
                                  : theme.colorScheme.outline
                                      .withValues(alpha: 0.1),
                              width: isNewComment ? 2 : 1,
                            ),
                            boxShadow: isNewComment
                                ? [
                                    BoxShadow(
                                      color: theme.colorScheme.primary
                                          .withValues(
                                              alpha: 0.2 * animationValue),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: theme.colorScheme.secondary
                                        .withValues(alpha: 0.1),
                                    radius: 16,
                                    child: Text(
                                      commentUserName.isNotEmpty
                                          ? commentUserName[0].toUpperCase()
                                          : 'U',
                                      style: TextStyle(
                                        color: theme.colorScheme.secondary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppTheme.spacingMd),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              commentUserName,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            if (isNewComment) ...[
                                              const SizedBox(
                                                  width: AppTheme.spacingXs),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      theme.colorScheme.primary,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          AppTheme.radiusSm),
                                                ),
                                                child: const Text(
                                                  'NEW',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 8,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        Text(
                                          _formatDate(DateTime.parse(
                                              comment['created_at'])),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme.colorScheme.onSurface
                                                .withValues(alpha: 0.6),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppTheme.spacingMd),
                              Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.all(AppTheme.spacingMd),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface
                                      .withValues(alpha: 0.3),
                                  borderRadius:
                                      BorderRadius.circular(AppTheme.radiusSm),
                                ),
                                child: Text(
                                  comment['text'],
                                  style: theme.textTheme.bodyMedium
                                      ?.copyWith(height: 1.4),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: theme.cardColor,
              border: Border(
                top: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.2),
                ),
              ),
            ),
            child: _CommentInput(
                ideaId: widget.idea.serverId ?? widget.idea.id ?? 0),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown';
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

class _CommentInput extends StatefulWidget {
  final int ideaId;

  const _CommentInput({required this.ideaId});

  @override
  State<_CommentInput> createState() => _CommentInputState();
}

class _CommentInputState extends State<_CommentInput> {
  final TextEditingController _controller = TextEditingController();
  bool _isSubmitting = false;

  void _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
    });

    final commentViewModel =
        Provider.of<CommentViewModel>(context, listen: false);
    await commentViewModel.addComment(text, widget.ideaId);

    if (mounted) {
      _controller.clear();
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            enabled: !_isSubmitting,
            decoration: InputDecoration(
              hintText: _isSubmitting ? 'Sending...' : 'Write your comment...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                borderSide: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                borderSide: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                borderSide: BorderSide(
                  color: theme.colorScheme.primary,
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingLg, vertical: AppTheme.spacingMd),
            ),
            maxLines: 1,
            onSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(width: AppTheme.spacingMd),
        FloatingActionButton(
          onPressed: _isSubmitting ? null : _submit,
          mini: true,
          backgroundColor: _isSubmitting
              ? theme.colorScheme.outline
              : theme.colorScheme.primary,
          foregroundColor: Colors.white,
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.send),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
