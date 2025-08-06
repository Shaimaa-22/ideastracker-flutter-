import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../view_models/community_view_model.dart';
import '../../models/community.dart';
import 'create_communities_page.dart';
import 'community_details_page.dart';
import '../../utils/app_theme.dart';
import 'package:fluttertoast/fluttertoast.dart';

class CommunitiesListPage extends StatefulWidget {
  const CommunitiesListPage({super.key});

  @override
  State<CommunitiesListPage> createState() => _CommunitiesListPageState();
}

class _CommunitiesListPageState extends State<CommunitiesListPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'all';
  String _selectedSort = 'newest';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _searchController.addListener(_onSearchChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CommunityViewModel>(context, listen: false)
          .loadAllDiscoverableCommunities();
      Provider.of<CommunityViewModel>(context, listen: false)
          .loadUserCommunities();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
    });
  }

  Future<void> _refreshData(CommunityViewModel viewModel) async {
    await viewModel.loadAllDiscoverableCommunities();
    await viewModel.loadUserCommunities();
  }

  List<Community> _getFilteredAndSortedCommunities(
      List<Community> communities, String query, String filter, String sort) {
    List<Community> filteredCommunities = communities.where((community) {
      final matchesSearch = query.isEmpty ||
          community.name.toLowerCase().contains(query.toLowerCase()) ||
          (community.description?.toLowerCase().contains(query.toLowerCase()) ??
              false);

      final matchesFilter = filter == 'all' ||
          (filter == 'public' && community.type == 'public') ||
          (filter == 'private' && community.type == 'private');

      return matchesSearch && matchesFilter;
    }).toList();

    // Apply sorting
    filteredCommunities.sort((a, b) {
      switch (sort) {
        case 'name_asc':
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case 'name_desc':
          return b.name.toLowerCase().compareTo(a.name.toLowerCase());
        case 'oldest':
          if (a.createdAt == null && b.createdAt == null) return 0;
          if (a.createdAt == null) return 1;
          if (b.createdAt == null) return -1;
          return a.createdAt!.compareTo(b.createdAt!);
        case 'newest':
        default:
          if (a.createdAt == null && b.createdAt == null) return 0;
          if (a.createdAt == null) return 1;
          if (b.createdAt == null) return -1;
          return b.createdAt!.compareTo(a.createdAt!);
      }
    });

    return filteredCommunities;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 768;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Communities'),
        elevation: 0,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: IconButton(
              icon: const Icon(Icons.add_rounded),
              onPressed: () => _navigateToCreateCommunity(context),
              tooltip: 'Create New Community',
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: theme.colorScheme.primary,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor:
              theme.colorScheme.onSurface.withValues(alpha: 0.6),
          labelStyle:
              theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
          unselectedLabelStyle: theme.textTheme.labelLarge,
          tabs: const [
            Tab(text: 'All Communities'),
            Tab(text: 'My Communities'),
            Tab(text: 'My Created'),
          ],
        ),
      ),
      body: Consumer<CommunityViewModel>(
        builder: (context, viewModel, child) {
          if (viewModel.isLoading &&
              viewModel.allDiscoverableCommunities.isEmpty && // Updated
              viewModel.userCommunities.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: AppTheme.spacingMd),
                  Text(
                    'Loading communities...',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            );
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildTabContent(viewModel.allDiscoverableCommunities, viewModel,
                  theme, isDesktop),
              _buildTabContent(
                  viewModel.userCommunities, viewModel, theme, isDesktop),
              _buildTabContent(
                  viewModel.userCommunities
                      .where((c) => c.leaderId == viewModel.currentUserId)
                      .toList(),
                  viewModel,
                  theme,
                  isDesktop),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToCreateCommunity(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create Community'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
      ),
    );
  }

  Widget _buildTabContent(List<Community> communities,
      CommunityViewModel viewModel, ThemeData theme, bool isDesktop) {
    final filteredAndSortedCommunities = _getFilteredAndSortedCommunities(
        communities, _searchQuery, _selectedFilter, _selectedSort);

    return RefreshIndicator(
      onRefresh: () => _refreshData(viewModel),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? AppTheme.spacing2Xl : AppTheme.spacingMd,
              vertical: AppTheme.spacingMd,
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search communities...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.surfaceContainerHighest,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
                const SizedBox(height: AppTheme.spacingMd),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedFilter,
                        decoration: InputDecoration(
                          labelText: 'Filter by Type',
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMd),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: theme.colorScheme.surfaceContainerHighest,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacingMd),
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'all', child: Text('All Types')),
                          DropdownMenuItem(
                              value: 'public', child: Text('Public')),
                          DropdownMenuItem(
                              value: 'private', child: Text('Private')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedFilter = value!;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingMd),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedSort,
                        decoration: InputDecoration(
                          labelText: 'Sort by',
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMd),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: theme.colorScheme.surfaceContainerHighest,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacingMd),
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'newest', child: Text('Newest')),
                          DropdownMenuItem(
                              value: 'oldest', child: Text('Oldest')),
                          DropdownMenuItem(
                              value: 'name_asc', child: Text('Name (A-Z)')),
                          DropdownMenuItem(
                              value: 'name_desc', child: Text('Name (Z-A)')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedSort = value!;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: filteredAndSortedCommunities.isEmpty
                ? _buildEmptyState(
                    theme,
                    'No communities found matching your criteria.',
                    Icons.search_off,
                    'Try adjusting your search, filter, or sort options.',
                  )
                : _buildCommunityGrid(context, filteredAndSortedCommunities,
                    theme, isDesktop, viewModel),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
      ThemeData theme, String title, IconData icon, String subtitle) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 64,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.8)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => _navigateToCreateCommunity(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create New Community'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingLg,
                    vertical: AppTheme.spacingMd),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommunityGrid(BuildContext context, List<Community> communities,
      ThemeData theme, bool isDesktop, CommunityViewModel viewModel) {
    final screenWidth = MediaQuery.of(context).size.width;
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? AppTheme.spacing2Xl : AppTheme.spacingMd,
        vertical: AppTheme.spacingMd,
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: isDesktop ? 3 : (screenWidth > 600 ? 2 : 1),
          crossAxisSpacing: AppTheme.spacingMd,
          mainAxisSpacing: AppTheme.spacingMd,
          childAspectRatio: 1.5,
        ),
        itemCount: communities.length,
        itemBuilder: (context, index) {
          final community = communities[index];
          return _buildCommunityCard(context, community, theme,
              isUserCommunity: viewModel.userCommunities.contains(community));
        },
      ),
    );
  }

  Widget _buildCommunityCard(
      BuildContext context, Community community, ThemeData theme,
      {required bool isUserCommunity}) {
    final communityViewModel = Provider.of<CommunityViewModel>(context);
    final membershipStatus =
        communityViewModel.getMembershipStatus(community.id!);
    final bool isMember = membershipStatus == 'accepted';
    final bool isPending = membershipStatus == 'pending';
    final bool isNotMember = membershipStatus == 'not_member';

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.95, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Container(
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
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.1),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) =>
                            CommunityDetailPage(community: community)),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.spacingMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            community.type == 'public'
                                ? Icons.public
                                : Icons.lock,
                            size: 20,
                            color: community.type == 'public'
                                ? Colors.green
                                : Colors.orange,
                          ),
                          const SizedBox(width: AppTheme.spacingXs),
                          Text(
                            community.type == 'public' ? 'Public' : 'Private',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: community.type == 'public'
                                  ? Colors.green
                                  : Colors.orange,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          if (community.leaderId ==
                              communityViewModel.currentUserId)
                            Icon(Icons.star,
                                color: Colors.amber,
                                size: 20,
                                semanticLabel: 'Leader'),
                          if (isMember &&
                              community.leaderId !=
                                  communityViewModel.currentUserId)
                            Chip(
                              label: const Text('Joined'),
                              backgroundColor: Colors.green.shade100,
                              labelStyle:
                                  TextStyle(color: Colors.green.shade800),
                              avatar: Icon(Icons.check_circle,
                                  color: Colors.green.shade800),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppTheme.radiusSm)),
                            ),
                          if (isPending)
                            Chip(
                              label: const Text('Pending'),
                              backgroundColor: Colors.orange.shade100,
                              labelStyle:
                                  TextStyle(color: Colors.orange.shade800),
                              avatar: Icon(Icons.hourglass_empty,
                                  color: Colors.orange.shade800),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppTheme.radiusSm)),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spacingSm),
                      Text(
                        community.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppTheme.spacingXs),
                      Expanded(
                        child: Text(
                          community.description ?? 'No description provided.',
                          style: theme.textTheme.bodyMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingSm),
                      if (isNotMember &&
                          community.leaderId !=
                              communityViewModel.currentUserId)
                        Align(
                          alignment: Alignment.bottomRight,
                          child: ElevatedButton(
                            onPressed: () {
                              communityViewModel.requestToJoinCommunity(
                                  community.id!, community.type);
                              Fluttertoast.showToast(
                                msg: community.type == 'public'
                                    ? 'Joining ${community.name}...'
                                    : 'Requesting to join ${community.name}...',
                                toastLength: Toast.LENGTH_SHORT,
                                gravity: ToastGravity.BOTTOM,
                                backgroundColor:
                                    Colors.blue, // Or a suitable color
                                textColor: Colors.white,
                                fontSize: 16.0,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colorScheme.secondary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: AppTheme.spacingMd,
                                  vertical: AppTheme.spacingSm),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusMd),
                              ),
                            ),
                            child: Text(community.type == 'public'
                                ? 'Join Community'
                                : 'Request to Join'),
                          ),
                        )
                      else
                        Align(
                          alignment: Alignment.bottomRight,
                          child: Text(
                            'Created ${_formatDate(community.createdAt)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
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

  void _navigateToCreateCommunity(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CreateCommunityPage()),
    );
  }
}
