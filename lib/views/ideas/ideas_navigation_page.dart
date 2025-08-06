import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../view_models/idea_viewmodel.dart';
import '../../view_models/community_view_model.dart';
import '../../view_models/comment_viewmodel.dart';
import '../../utils/app_theme.dart';
import '../communities/communities_list_page.dart';
import '../debug/log_viewer_page.dart';
import 'idea_entry_page.dart';
import 'ideas_list_page.dart';

class IdeasNavigationPage extends StatefulWidget {
  final int userId;
  final String userName;

  const IdeasNavigationPage({
    super.key,
    required this.userId,
    this.userName = 'Unknown User',
  });

  @override
  State<IdeasNavigationPage> createState() => _IdeasNavigationPageState();
}

class _IdeasNavigationPageState extends State<IdeasNavigationPage>
    with TickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  late final List<Widget> _pages;

  final List<NavigationItem> _navItems = const [
    NavigationItem(
      icon: Icons.edit,
      activeIcon: Icons.edit_note,
      label: 'Capture',
    ),
    NavigationItem(
      icon: Icons.lightbulb_outline,
      activeIcon: Icons.lightbulb,
      label: 'My Ideas',
    ),
    NavigationItem(
      icon: Icons.groups,
      activeIcon: Icons.group,
      label: 'Communities',
    ),
  ];

  @override
  void initState() {
    super.initState();

    _pages = [
      const IdeaEntryPage(key: ValueKey('capturePage')),
      const IdeasListPage(key: ValueKey('myIdeasPage')),
      const CommunitiesListPage(key: ValueKey('communitiesPage')),
    ];

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.95,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ideaViewModel = Provider.of<IdeaViewModel>(context, listen: false);
      final communityViewModel =
          Provider.of<CommunityViewModel>(context, listen: false);
      final commentViewModel =
          Provider.of<CommentViewModel>(context, listen: false);

      ideaViewModel.setCurrentUserId(widget.userId);
      ideaViewModel.setCurrentUserName(widget.userName);
      communityViewModel.setCurrentUserId(widget.userId);
      commentViewModel.setCurrentUserId(widget.userId);
    });

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
      });

      _animationController.reset();
      _animationController.forward();
    }
  }

  void _navigateToLogViewer(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const LogViewerPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: animation.drive(
              Tween(begin: const Offset(1.0, 0.0), end: Offset.zero),
            ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: true,
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          automaticallyImplyLeading: false,
          actions: [
            Container(
              margin: const EdgeInsets.only(right: AppTheme.spacingSm),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: IconButton(
                icon: const Icon(Icons.bug_report_rounded),
                onPressed: () => _navigateToLogViewer(context),
                tooltip: 'View Logs & Errors',
              ),
            ),
          ],
        ),
        body: ScaleTransition(
          scale: _scaleAnimation,
          child: _pages[_selectedIndex],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          items: _navItems
              .map(
                (item) => BottomNavigationBarItem(
                  icon: Icon(item.icon),
                  activeIcon: Icon(item.activeIcon),
                  label: item.label,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class NavigationItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const NavigationItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
