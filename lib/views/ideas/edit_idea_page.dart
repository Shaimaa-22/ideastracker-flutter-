import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../models/idea.dart';
import '../../models/community.dart';
import '../../view_models/idea_viewmodel.dart';
import '../../view_models/community_view_model.dart';
import '../../services/ai_service.dart';
import '../../utils/app_theme.dart';

class IdeaEditPage extends StatefulWidget {
  final Idea idea;

  const IdeaEditPage({super.key, required this.idea});

  @override
  State<IdeaEditPage> createState() => _IdeaEditPageState();
}

class _IdeaEditPageState extends State<IdeaEditPage> {
  late TextEditingController _controller;
  bool _hasChanges = false;
  bool _isEnhancing = false;
  List<int> _selectedCommunityIds = [];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.idea.text);
    _controller.addListener(_onTextChanged);
    _selectedCommunityIds = List.from(widget.idea.sharedCommunityIds ?? []);
  }

  void _onTextChanged() {
    final hasTextChanges = _controller.text.trim() != widget.idea.text.trim();
    final hasCommunityChanges = !_listEquals(
        _selectedCommunityIds, widget.idea.sharedCommunityIds ?? []);

    if ((hasTextChanges || hasCommunityChanges) != _hasChanges) {
      setState(() {
        _hasChanges = hasTextChanges || hasCommunityChanges;
      });
    }
  }

  // Helper to compare two lists
  bool _listEquals(List<int> list1, List<int> list2) {
    if (list1.length != list2.length) return false;
    list1.sort();
    list2.sort();
    for (int i = 0; i < list1.length; i++) {
      if (list1[i] != list2[i]) return false;
    }
    return true;
  }

  void _showSuccessToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.green,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  void _showErrorToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.red,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  void _showInfoToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.blue,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  void _enhanceWithAI() async {
    if (_controller.text.trim().isEmpty) {
      if (mounted) {
        _showErrorToast('Please add some text to enhance');
      }
      return;
    }

    setState(() {
      _isEnhancing = true;
    });

    try {
      final originalText = _controller.text;
      final enhancedText = await AIService.enhanceIdea(originalText);

      if (mounted) {
        setState(() {
          _controller.text = enhancedText;
          _isEnhancing = false;
          _onTextChanged();
        });

        _showSuccessToast('Idea enhanced with AI suggestions!');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isEnhancing = false;
        });
        _showErrorToast('Error enhancing idea: $e');
      }
    }
  }

  void _saveChanges() async {
    if (!_hasChanges) {
      Navigator.pop(context);
      return;
    }

    final newText = _controller.text.trim();
    if (newText.isEmpty) {
      if (mounted) {
        _showErrorToast('Idea text cannot be empty');
      }
      return;
    }

    final ideaViewModel = Provider.of<IdeaViewModel>(context, listen: false);
    final updatedIdea = widget.idea.copyWith(
      text: newText,
      isSynced: false,
      sharedCommunityIds: _selectedCommunityIds,
    );

    try {
      await ideaViewModel.updateIdea(updatedIdea, _selectedCommunityIds);
      if (mounted) {
        _showSuccessToast('Idea updated successfully!');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        _showErrorToast('Error updating idea: $e');
      }
    }
  }

  void _discardChanges() {
    if (!_hasChanges) {
      Navigator.pop(context);
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        title: const Text('Discard Changes?'),
        content: const Text(
          'You have unsaved changes. Are you sure you want to discard them?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
              _showInfoToast('Changes discarded');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
  }

  void _showCommunitySelectionDialog(
      List<Community> availableCommunities, bool areCommunitiesLoading) async {
    List<int> tempSelectedCommunityIds = List.from(_selectedCommunityIds);

    final result = await showDialog<List<int>>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateInDialog) {
            return AlertDialog(
              title: const Text('Select Communities'),
              content: areCommunitiesLoading
                  ? SizedBox(
                      height: 100,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    )
                  : SizedBox(
                      width: double.maxFinite,
                      height: 300, // Fixed height for the scrollable list
                      child: ListView.builder(
                        itemCount: availableCommunities.length + 1,
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return CheckboxListTile(
                              title: const Text('My Private Ideas'),
                              value: tempSelectedCommunityIds.isEmpty,
                              onChanged: (bool? selected) {
                                setStateInDialog(() {
                                  if (selected == true) {
                                    tempSelectedCommunityIds
                                        .clear(); // Select private means no communities
                                  }
                                });
                              },
                              activeColor:
                                  Theme.of(context).colorScheme.primary,
                              checkColor: Colors.white,
                              controlAffinity: ListTileControlAffinity.leading,
                            );
                          } else {
                            final community = availableCommunities[index - 1];
                            final isSelected =
                                tempSelectedCommunityIds.contains(community.id);
                            return CheckboxListTile(
                              title: Text(community.name),
                              value: isSelected,
                              onChanged: (bool? selected) {
                                setStateInDialog(() {
                                  if (selected == true) {
                                    tempSelectedCommunityIds.add(community.id!);
                                  } else {
                                    tempSelectedCommunityIds
                                        .remove(community.id);
                                  }
                                  // If any community is selected, deselect "My Private Ideas" implicitly
                                  if (tempSelectedCommunityIds.isNotEmpty &&
                                      tempSelectedCommunityIds.isEmpty) {
                                    tempSelectedCommunityIds.clear();
                                  }
                                });
                              },
                              activeColor:
                                  Theme.of(context).colorScheme.primary,
                              checkColor: Colors.white,
                              controlAffinity: ListTileControlAffinity.leading,
                            );
                          }
                        },
                      ),
                    ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, tempSelectedCommunityIds),
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      setState(() {
        _selectedCommunityIds = result;
        _onTextChanged();
      });
      _showInfoToast('Community selection updated');
    }
  }

  String _getCommunitySelectionText(List<Community> availableCommunities) {
    if (_selectedCommunityIds.isEmpty) {
      return 'My Private Ideas';
    } else {
      final selectedNames = availableCommunities
          .where((c) => _selectedCommunityIds.contains(c.id))
          .map((c) => c.name)
          .toList();
      if (selectedNames.isEmpty) {
        return 'No communities selected';
      } else if (selectedNames.length == 1) {
        return selectedNames.first;
      } else {
        return '${selectedNames.length} communities selected';
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 768;

    final communityViewModel = Provider.of<CommunityViewModel>(context);
    final List<Community> availableCommunities =
        communityViewModel.userCommunities;
    final bool areCommunitiesLoading = communityViewModel.isLoading;

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _hasChanges) {
          _discardChanges();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit Idea'),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: _discardChanges,
          ),
          actions: [
            if (_hasChanges)
              Container(
                margin: const EdgeInsets.only(right: AppTheme.spacingMd),
                child: ElevatedButton.icon(
                  onPressed: _saveChanges,
                  icon: const Icon(Icons.save, size: 18),
                  label: const Text('Save'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                          AppTheme.radiusLg), // More rounded
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingMd,
                      vertical: AppTheme.spacingSm,
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? AppTheme.spacing2Xl : AppTheme.spacingLg,
              vertical: AppTheme.spacingLg,
            ),
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Idea Info Card
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacingMd),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(
                            AppTheme.radiusLg), // More rounded
                        border: Border.all(
                          color:
                              theme.colorScheme.outline.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: theme.colorScheme.primary,
                                size: 20,
                              ),
                              const SizedBox(width: AppTheme.spacingSm),
                              Text(
                                'Idea Information',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spacingSm),
                          Row(
                            children: [
                              Icon(
                                Icons.person_outline_rounded, // Added user icon
                                size: 16,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                              ),
                              const SizedBox(width: AppTheme.spacingXs),
                              Text(
                                widget.idea.userName ?? 'Unknown User',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.6),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                widget.idea.isSynced
                                    ? Icons.cloud_done
                                    : Icons.cloud_off,
                                size: 16,
                                color: widget.idea.isSynced
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                              const SizedBox(width: AppTheme.spacingXs),
                              Text(
                                widget.idea.isSynced ? 'Synced' : 'Local only',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: widget.idea.isSynced
                                      ? Colors.green
                                      : Colors.orange,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                _formatDate(widget.idea.createdAt),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.6),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppTheme.spacingLg),

                    // Edit Area
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacingLg),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(
                            AppTheme.radius2Xl), // More rounded
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Text Editor
                          Container(
                            height: 300,
                            padding: const EdgeInsets.all(AppTheme.spacingMd),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface
                                  .withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(
                                  AppTheme.radiusLg), // More rounded
                              border: Border.all(
                                color: theme.colorScheme.outline
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            child: TextField(
                              controller: _controller,
                              decoration: InputDecoration(
                                hintText: "Edit your idea here...",
                                hintStyle: TextStyle(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.6),
                                  fontSize: 16,
                                ),
                                border: InputBorder.none,
                              ),
                              maxLines: null,
                              expands: true,
                              style: theme.textTheme.bodyLarge,
                              textAlignVertical: TextAlignVertical.top,
                            ),
                          ),

                          const SizedBox(height: AppTheme.spacingSm),

                          // Character Count
                          Text(
                            '${_controller.text.length} characters',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                            ),
                            textAlign: TextAlign.right,
                          ),

                          const SizedBox(height: AppTheme.spacingLg),

                          // Community Selection Button
                          Text(
                            'Share in Communities (Optional):',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacingSm),
                          Container(
                            decoration: BoxDecoration(
                              color: theme
                                  .cardColor, // Background color for the button area
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusLg),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                              border: Border.all(
                                color: theme.colorScheme.outline
                                    .withValues(alpha: .3),
                              ),
                            ),
                            child: ElevatedButton(
                              onPressed: () => _showCommunitySelectionDialog(
                                  availableCommunities, areCommunitiesLoading),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors
                                    .transparent, // Make button background transparent to show container's color
                                foregroundColor: theme.colorScheme.onSurface,
                                padding: const EdgeInsets.symmetric(
                                    vertical: AppTheme.spacingMd,
                                    horizontal: AppTheme.spacingLg),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppTheme.radiusLg),
                                ),
                                elevation:
                                    0, // No elevation on the button itself
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    // Use Expanded to prevent text overflow
                                    child: Text(
                                      _getCommunitySelectionText(
                                          availableCommunities),
                                      style:
                                          theme.textTheme.bodyLarge?.copyWith(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.8),
                                      ),
                                      overflow: TextOverflow
                                          .ellipsis, // Handle long text
                                    ),
                                  ),
                                  Icon(Icons.arrow_drop_down,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.6)),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: AppTheme.spacingLg),

                          // AI Enhancement Button
                          Container(
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusLg),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.colorScheme.tertiary
                                      .withValues(alpha: 0.2), // Use cute pink
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ElevatedButton.icon(
                              onPressed: _isEnhancing ? null : _enhanceWithAI,
                              icon: _isEnhancing
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.auto_awesome, size: 20),
                              label: Text(
                                _isEnhancing
                                    ? 'Enhancing...'
                                    : 'Enhance with AI',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colorScheme.tertiary
                                    .withValues(alpha: 0.1), // Use cute pink
                                foregroundColor:
                                    theme.colorScheme.tertiary, // Use cute pink
                                padding: const EdgeInsets.symmetric(
                                    vertical: AppTheme.spacingMd),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                      AppTheme.radiusLg), // More rounded
                                ),
                                elevation: 0,
                              ),
                            ),
                          ),

                          const SizedBox(height: AppTheme.spacingLg),

                          // Action Buttons
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _discardChanges,
                                  icon: const Icon(Icons.close, size: 18),
                                  label: const Text('Cancel'),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: AppTheme.spacingMd),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                          AppTheme.radiusLg), // More rounded
                                    ),
                                    side: BorderSide(
                                      color: theme.colorScheme.outline,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppTheme.spacingMd),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _hasChanges ? _saveChanges : null,
                                  icon: const Icon(Icons.save, size: 18),
                                  label: const Text('Save Changes'),
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: AppTheme.spacingMd),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                          AppTheme.radiusLg), // More rounded
                                    ),
                                    backgroundColor: _hasChanges
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.surface,
                                    foregroundColor: _hasChanges
                                        ? Colors.white
                                        : theme.colorScheme.onSurface
                                            .withValues(alpha: 0.5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppTheme.spacingLg),

                    // Tips Section
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacingMd),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(
                            AppTheme.radiusLg), // More rounded
                        border: Border.all(
                          color:
                              theme.colorScheme.outline.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.tips_and_updates_rounded,
                                color: theme.colorScheme.primary,
                                size: 20,
                              ),
                              const SizedBox(width: AppTheme.spacingSm),
                              Text(
                                'Editing Tips',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spacingSm),
                          Text(
                            '• Use the AI enhancement feature to expand your ideas\n'
                            '• Changes are automatically detected and highlighted\n'
                            '• Modified ideas will be marked as unsynced until saved\n'
                            '• Your original creation date is preserved\n'
                            '• Select communities to share your idea, or keep it private by selecting "My Private Ideas"',
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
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
