import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/community.dart';
import '../../view_models/community_view_model.dart';
import '../../view_models/idea_viewmodel.dart';
import 'posts_section.dart';
import 'members_section.dart';
import 'requests_section.dart';

class CommunityDetailPage extends StatefulWidget {
  final Community community;

  const CommunityDetailPage({super.key, required this.community});

  @override
  State<CommunityDetailPage> createState() => _CommunityDetailPageState();
}

class _CommunityDetailPageState extends State<CommunityDetailPage> {
  String _currentTab = 'posts';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CommunityViewModel>(context, listen: false)
          .loadCommunityMembers(widget.community.id!);
      Provider.of<CommunityViewModel>(context, listen: false)
          .getPendingRequests(widget.community.id!);
      Provider.of<IdeaViewModel>(context, listen: false)
          .loadIdeasForCommunity(widget.community.id!);
    });
  }

  @override
  Widget build(BuildContext context) {
    final communityViewModel = Provider.of<CommunityViewModel>(context);
    final bool isLeader =
        communityViewModel.currentUserId == widget.community.leaderId;

    return Scaffold(
      appBar: AppBar(title: Text(widget.community.name)),
      body: Column(
        children: [
          _buildTabBar(isLeader),
          Expanded(
            child: _buildTabContent(isLeader),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(bool isLeader) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildTabButton('posts', 'Posts'),
        _buildTabButton('members', 'Members'),
        if (isLeader) _buildTabButton('requests', 'Requests'),
      ],
    );
  }

  Widget _buildTabButton(String tab, String label) {
    final isSelected = _currentTab == tab;
    return TextButton(
      onPressed: () {
        setState(() => _currentTab = tab);
      },
      child: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
        ),
      ),
    );
  }

  Widget _buildTabContent(bool isLeader) {
    switch (_currentTab) {
      case 'members':
        return MembersSection(communityId: widget.community.id!);
      case 'requests':
        return RequestsSection(
            communityId: widget.community.id!, isLeader: isLeader);
      case 'posts':
      default:
        return PostsSection(communityId: widget.community.id!);
    }
  }
}
