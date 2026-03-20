import 'package:flutter/material.dart';

import '../../core/models/portal_user.dart';
import '../../core/models/user_role_assignment.dart';
import '../../core/services/portal_database_service.dart';
import 'profile_information_page.dart';
import 'security_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.onOpenRoleAssignments,
    required this.onOpenSignupApprovals,
    required this.onLogout,
  });

  final VoidCallback onOpenRoleAssignments;
  final VoidCallback onOpenSignupApprovals;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentUser = PortalDatabaseService.instance.currentUser;
    final roleAssignmentsFuture = currentUser == null
        ? Future<Map<String, List<UserRoleAssignment>>>.value(const {})
        : PortalDatabaseService.instance.getRoleAssignmentsByUserIds([
            currentUser.id,
          ]);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF9FAFB), Color(0xFFF2F4F7)],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 120),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Settings', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'Manage account access and portal tools.',
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                FutureBuilder<Map<String, List<UserRoleAssignment>>>(
                  future: roleAssignmentsFuture,
                  builder: (context, snapshot) {
                    final assignments = currentUser == null
                        ? const <UserRoleAssignment>[]
                        : (snapshot.data?[currentUser.id] ??
                              const <UserRoleAssignment>[]);
                    final role = assignments.isEmpty
                        ? 'No role assigned'
                        : assignments.first.position;
                    final isMainAdmin = assignments.any((assignment) {
                      final normalized = assignment.position
                          .trim()
                          .toLowerCase();
                      return normalized == 'portal administrator' ||
                          normalized == 'main admin';
                    });

                    void showNoAccessMessage() {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('You dont have access to this'),
                        ),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (currentUser != null) ...[
                          Card(
                            elevation: 0,
                            margin: EdgeInsets.zero,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                              side: const BorderSide(color: Color(0xFFE5E7EB)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: _ProfileCard(
                                user: currentUser,
                                role: role,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        Card(
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: 7,
                            // ignore: unnecessary_underscores
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              return switch (index) {
                                0 => ListTile(
                                  leading: const Icon(
                                    Icons.person_outline_rounded,
                                  ),
                                  title: const Text('Profile Information'),
                                  subtitle: const Text(
                                    'Edit your name and email.',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            const ProfileInformationPage(),
                                      ),
                                    );
                                  },
                                ),
                                1 => ListTile(
                                  leading: const Icon(
                                    Icons.lock_outline_rounded,
                                  ),
                                  title: const Text('Security'),
                                  subtitle: const Text('Update your password.'),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const SecurityPage(),
                                      ),
                                    );
                                  },
                                ),
                                2 => ListTile(
                                  leading: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                  ),
                                  title: const Text('Messages'),
                                  subtitle: const Text(
                                    'Message individuals for collaboration.',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'This feature is still under development.',
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                3 => ListTile(
                                  leading: const Icon(
                                    Icons.assignment_ind_outlined,
                                  ),
                                  title: const Text('Role Assignments'),
                                  subtitle: const Text(
                                    'Manage member access roles.',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: isMainAdmin
                                      ? onOpenRoleAssignments
                                      : showNoAccessMessage,
                                ),
                                4 => ListTile(
                                  leading: const Icon(
                                    Icons.verified_user_outlined,
                                  ),
                                  title: const Text('Signup Approvals'),
                                  subtitle: const Text(
                                    'Review pending signups.',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: isMainAdmin
                                      ? onOpenSignupApprovals
                                      : showNoAccessMessage,
                                ),
                                5 => ListTile(
                                  leading: const Icon(
                                    Icons.table_chart_outlined,
                                  ),
                                  title: const Text('Export to Excel'),
                                  subtitle: const Text(
                                    'Allow exporting data to Excel.',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'This feature is still under development.',
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                _ => ListTile(
                                  leading: const Icon(Icons.logout_rounded),
                                  title: const Text('Logout'),
                                  subtitle: const Text(
                                    'Sign out of your account.',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: () async {
                                    final shouldLogout = await showDialog<bool>(
                                      context: context,
                                      builder: (context) {
                                        return AlertDialog(
                                          title: const Text('Logout'),
                                          content: const Text(
                                            'Are you sure you want to logout?',
                                          ),
                                          actionsAlignment:
                                              MainAxisAlignment.end,
                                          actions: [
                                            TextButton(
                                              style: TextButton.styleFrom(
                                                minimumSize: const Size(0, 44),
                                              ),
                                              onPressed: () => Navigator.of(
                                                context,
                                              ).pop(false),
                                              child: const Text('Cancel'),
                                            ),
                                            ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                minimumSize: const Size(0, 44),
                                              ),
                                              onPressed: () => Navigator.of(
                                                context,
                                              ).pop(true),
                                              child: const Text('Logout'),
                                            ),
                                          ],
                                        );
                                      },
                                    );

                                    if (shouldLogout == true) {
                                      onLogout();
                                    }
                                  },
                                ),
                              };
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user, required this.role});

  final PortalUser user;
  final String role;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          height: 62,
          width: 62,
          decoration: BoxDecoration(
            color: const Color(0xFF111827),
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: Text(
            user.initials,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.fullName, style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(user.email, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 4),
              Text('Role: $role', style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
