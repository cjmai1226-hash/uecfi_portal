import 'package:flutter/material.dart';

import '../../core/models/portal_user.dart';
import '../../core/models/user_role_assignment.dart';
import '../../core/services/portal_database_service.dart';
import 'role_assignment_details_page.dart';
import 'role_assignment_form_page.dart';

class RoleAssignmentsPage extends StatefulWidget {
  const RoleAssignmentsPage({super.key});

  @override
  State<RoleAssignmentsPage> createState() => _RoleAssignmentsPageState();
}

class _RoleAssignmentsPageState extends State<RoleAssignmentsPage> {
  final _databaseService = PortalDatabaseService.instance;
  final _searchController = TextEditingController();
  String _selectedRoleFilter = 'All Users';

  static const _roleFilters = [
    'All Users',
    'National Admin',
    'District Admin',
    'Area Admin',
    'Local Admin',
  ];

  List<PortalUser> _users = const [];
  Map<String, List<UserRoleAssignment>> _assignmentsByUser = const {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final users = await _databaseService.getApprovedUsers();
    final assignments = await _databaseService.getRoleAssignmentsByUserIds(
      users.map((user) => user.id).toList(),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _users = users;
      _assignmentsByUser = assignments;
      _isLoading = false;
    });
  }

  List<PortalUser> get _filteredUsers {
    final query = _searchController.text.trim().toLowerCase();
    return _users.where((user) {
      final matchesQuery =
          query.isEmpty ||
          user.fullName.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query) ||
          user.centerName.toLowerCase().contains(query);

      final assignments = _assignmentsByUser[user.id] ?? const [];
      final matchesRole =
          _selectedRoleFilter == 'All Users' ||
          assignments.any(
            (assignment) => assignment.position.toLowerCase().startsWith(
              _selectedRoleFilter.toLowerCase(),
            ),
          );

      return matchesQuery && matchesRole;
    }).toList();
  }

  Future<void> _openAssignRoleForm() async {
    final assigned = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const RoleAssignmentFormPage()),
    );

    if (assigned == true) {
      await _loadData();
    }
  }

  Future<void> _openAssignmentDetails(PortalUser user) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RoleAssignmentDetailsPage(
          user: user,
          assignments: _assignmentsByUser[user.id] ?? const [],
        ),
      ),
    );

    if (!mounted) {
      return;
    }

    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Role Assignments')),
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
                    'Role Assignments',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Assign a member to a different role in the portal and keep permissions aligned with church responsibilities.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _openAssignRoleForm,
                      icon: const Icon(Icons.assignment_ind_rounded),
                      label: const Text('Assign Role'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Search member',
                            hintText: 'Enter member name',
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      PopupMenuButton<String>(
                        tooltip: 'Filter users by role',
                        icon: const Icon(Icons.tune_rounded),
                        initialValue: _selectedRoleFilter,
                        onSelected: (value) {
                          setState(() {
                            _selectedRoleFilter = value;
                          });
                        },
                        itemBuilder: (context) {
                          return _roleFilters
                              .map(
                                (filter) => PopupMenuItem<String>(
                                  value: filter,
                                  child: Text(filter),
                                ),
                              )
                              .toList();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Filter: $_selectedRoleFilter',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  Text('List of Users', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  if (_isLoading)
                    const SizedBox(
                      height: 320,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_filteredUsers.isEmpty)
                    Text(
                      'No approved members match your search.',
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
                        itemCount: _filteredUsers.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final user = _filteredUsers[index];
                          return _AssignedUserTile(
                            user: user,
                            assignments:
                                _assignmentsByUser[user.id] ?? const [],
                            onTap: () => _openAssignmentDetails(user),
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

class _AssignedUserTile extends StatelessWidget {
  const _AssignedUserTile({
    required this.user,
    required this.assignments,
    required this.onTap,
  });

  final PortalUser user;
  final List<UserRoleAssignment> assignments;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final roleIndicator = assignments.isEmpty
        ? 'No role assigned'
        : assignments.map((assignment) => assignment.position).join(', ');

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      title: Text(
        user.fullName,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.email, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(roleIndicator, style: theme.textTheme.bodyMedium),
            ),
          ],
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
