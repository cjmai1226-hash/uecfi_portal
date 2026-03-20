import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/portal_database_service.dart';
import '../auth/login_page.dart';
import '../admin/role_assignments_page.dart';
import '../admin/signup_approvals_page.dart';
import '../members/members_page.dart';
import '../post/post_page.dart';
import '../settings/settings_page.dart';
import 'dashboard_page.dart';

class PortalShellPage extends StatefulWidget {
  const PortalShellPage({super.key});

  static const routeName = '/portal';

  @override
  State<PortalShellPage> createState() => _PortalShellPageState();
}

class _PortalShellPageState extends State<PortalShellPage> {
  static const _railBreakpoint = 900.0;
  static const _extendedRailBreakpoint = 1200.0;

  final _databaseService = PortalDatabaseService.instance;
  int _currentIndex = 0;
  bool? _railExpandedOverride;

  late final List<Widget> _pages = [
    const DashboardPage(),
    const MembersPage(),
    const PostPage(),
    SettingsPage(
      onOpenRoleAssignments: _openRoleAssignments,
      onOpenSignupApprovals: _openSignupApprovals,
      onLogout: _logout,
    ),
  ];

  void _goToTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _toggleRail(bool isExpanded) {
    setState(() {
      _railExpandedOverride = !isExpanded;
    });
  }

  void _openRoleAssignments() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const RoleAssignmentsPage()),
    );
  }

  void _openSignupApprovals() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SignupApprovalsPage()),
    );
  }

  void _openMessaging() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('This feature is not yet available.')),
    );
  }

  void _logout() {
    _databaseService.signOut();
    Navigator.pushNamedAndRemoveUntil(
      context,
      LoginPage.routeName,
      (route) => false,
    );
  }

  static const _destinations = [
    NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Home'),
    NavigationDestination(icon: Icon(Icons.groups_rounded), label: 'Members'),
    NavigationDestination(icon: Icon(Icons.campaign_outlined), label: 'Posts'),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      label: 'Settings',
    ),
  ];

  static const _railDestinations = [
    NavigationRailDestination(
      icon: Icon(Icons.grid_view_rounded),
      label: Text('Home'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.groups_rounded),
      label: Text('Members'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.campaign_outlined),
      label: Text('Posts'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.settings_outlined),
      label: Text('Settings'),
    ),
  ];

  Widget _buildMessagingFab(bool useNavigationRail) {
    if (useNavigationRail) {
      return FloatingActionButton.extended(
        heroTag: 'portalPagesMessagesFab',
        onPressed: _openMessaging,
        icon: const Icon(Icons.chat_bubble_outline_rounded),
        label: const Text('Messages'),
      );
    }

    return FloatingActionButton(
      heroTag: 'portalPagesMessagesFab',
      onPressed: _openMessaging,
      tooltip: 'Messages',
      child: const Icon(Icons.chat_bubble_outline_rounded),
    );
  }

  Widget _buildRailHeader(BuildContext context, bool useExtendedRail) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.fromLTRB(useExtendedRail ? 16 : 12, 12, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: useExtendedRail
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              tooltip: useExtendedRail
                  ? 'Collapse navigation rail'
                  : 'Expand navigation rail',
              onPressed: () => _toggleRail(useExtendedRail),
              icon: Icon(
                useExtendedRail ? Icons.menu_open_rounded : Icons.menu_rounded,
              ),
              style: IconButton.styleFrom(
                backgroundColor: colorScheme.surfaceContainerHighest,
                foregroundColor: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationRail(BuildContext context, bool useExtendedRail) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: useExtendedRail ? 240 : 80,
      color: colorScheme.surfaceContainer,
      child: NavigationRail(
        selectedIndex: _currentIndex,
        onDestinationSelected: _goToTab,
        extended: useExtendedRail,
        labelType: useExtendedRail
            ? NavigationRailLabelType.none
            : NavigationRailLabelType.none,
        minWidth: 80,
        minExtendedWidth: 240,
        groupAlignment: -0.85,
        leadingAtTop: true,
        useIndicator: true,
        backgroundColor: Colors.transparent,
        indicatorColor: colorScheme.secondaryContainer,
        selectedIconTheme: IconThemeData(
          color: colorScheme.onSecondaryContainer,
        ),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
        selectedLabelTextStyle: theme.textTheme.labelLarge?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: theme.textTheme.labelLarge?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
        leading: _buildRailHeader(context, useExtendedRail),
        destinations: _railDestinations,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useNavigationRail = constraints.maxWidth >= _railBreakpoint;
          final autoExtendedRail =
              constraints.maxWidth >= _extendedRailBreakpoint;
          final useExtendedRail =
              useNavigationRail && (_railExpandedOverride ?? autoExtendedRail);

          return Scaffold(
            floatingActionButton: _buildMessagingFab(useNavigationRail),
            body: SafeArea(
              child: useNavigationRail
                  ? Row(
                      children: [
                        _buildNavigationRail(context, useExtendedRail),
                        VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                        Expanded(
                          child: IndexedStack(
                            index: _currentIndex,
                            children: _pages,
                          ),
                        ),
                      ],
                    )
                  : IndexedStack(index: _currentIndex, children: _pages),
            ),
            bottomNavigationBar: useNavigationRail
                ? null
                : NavigationBar(
                    selectedIndex: _currentIndex,
                    onDestinationSelected: _goToTab,
                    destinations: _destinations,
                  ),
          );
        },
      ),
    );
  }
}
