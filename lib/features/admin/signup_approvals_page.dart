import 'package:flutter/material.dart';

import '../../core/models/portal_user.dart';
import '../../core/models/user_role_assignment.dart';
import '../../core/services/portal_database_service.dart';

class SignupApprovalsPage extends StatefulWidget {
  const SignupApprovalsPage({super.key});

  @override
  State<SignupApprovalsPage> createState() => _SignupApprovalsPageState();
}

class _SignupApprovalsPageState extends State<SignupApprovalsPage> {
  final _databaseService = PortalDatabaseService.instance;

  List<PortalUser> _pendingUsers = const [];
  Map<String, List<UserRoleAssignment>> _assignmentsByUser = const {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPendingUsers();
  }

  Future<void> _loadPendingUsers() async {
    final users = await _databaseService.getPendingUsers();
    final assignments = await _databaseService.getRoleAssignmentsByUserIds(
      users.map((user) => user.id).toList(),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _pendingUsers = users;
      _assignmentsByUser = assignments;
      _isLoading = false;
    });
  }

  Future<void> _updateApproval(PortalUser user, String status) async {
    await _databaseService.updateUserApprovalStatus(
      userId: user.id,
      status: status,
    );
    await _loadPendingUsers();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          status == 'approved'
              ? '${user.fullName} has been approved.'
              : '${user.fullName} has been declined.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Signup Approvals')),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF9FAFB), Color(0xFFF2F4F7)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Signup Approval Queue',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Approve each signup before the user can enter the portal and receive active access.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  if (_isLoading)
                    const SizedBox(
                      height: 300,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_pendingUsers.isEmpty)
                    Text(
                      'No pending signup users right now.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else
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
                        itemCount: _pendingUsers.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final user = _pendingUsers[index];
                          final assignments =
                              _assignmentsByUser[user.id] ??
                              const <UserRoleAssignment>[];

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            title: Text(
                              user.fullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${user.email} • ${user.centerSummary}',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Roles: ${assignments.map((assignment) => assignment.label).join(', ')}',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      OutlinedButton(
                                        onPressed: () =>
                                            _updateApproval(user, 'declined'),
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 44),
                                        ),
                                        child: const Text('Decline'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () =>
                                            _updateApproval(user, 'approved'),
                                        style: ElevatedButton.styleFrom(
                                          minimumSize: const Size(0, 44),
                                        ),
                                        child: const Text('Approve'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
