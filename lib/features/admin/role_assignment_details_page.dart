import 'package:flutter/material.dart';

import '../../core/models/portal_user.dart';
import '../../core/models/user_role_assignment.dart';
import '../../core/services/portal_database_service.dart';

class RoleAssignmentDetailsPage extends StatefulWidget {
  const RoleAssignmentDetailsPage({
    super.key,
    required this.user,
    required this.assignments,
  });

  final PortalUser user;
  final List<UserRoleAssignment> assignments;

  @override
  State<RoleAssignmentDetailsPage> createState() =>
      _RoleAssignmentDetailsPageState();
}

class _RoleAssignmentDetailsPageState extends State<RoleAssignmentDetailsPage> {
  final _databaseService = PortalDatabaseService.instance;
  late final List<UserRoleAssignment> _assignments;
  final Set<String> _removingRoleIds = <String>{};

  @override
  void initState() {
    super.initState();
    _assignments = List<UserRoleAssignment>.from(widget.assignments);
  }

  Future<void> _removeRole(UserRoleAssignment assignment) async {
    final shouldRemove = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Remove Role'),
          content: Text(
            'Remove ${assignment.level} - ${assignment.position} from ${widget.user.fullName}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (shouldRemove != true) {
      return;
    }

    setState(() {
      _removingRoleIds.add(assignment.id);
    });

    await _databaseService.removeRoleAssignment(assignmentId: assignment.id);

    if (!mounted) {
      return;
    }

    setState(() {
      _assignments.removeWhere((item) => item.id == assignment.id);
      _removingRoleIds.remove(assignment.id);
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Role assignment removed.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Role Assignment Details')),
      body: DecoratedBox(
        decoration: BoxDecoration(color: theme.colorScheme.surface),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.user.fullName,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Review assigned role details for this member.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  Text('Member Information', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 10),
                  Card(
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DetailRow(
                          label: 'Full Name',
                          value: widget.user.fullName,
                        ),
                        const Divider(height: 1),
                        _DetailRow(label: 'Email', value: widget.user.email),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Assigned Roles', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 10),
                  Card(
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    child: _assignments.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Text(
                              'No role assigned.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: EdgeInsets.zero,
                            itemCount: _assignments.length,
                            separatorBuilder: (context, index) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final assignment = _assignments[index];
                              return Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: _RoleRow(
                                  label: 'Role ${index + 1}',
                                  assignment: assignment,
                                  isRemoving: _removingRoleIds.contains(
                                    assignment.id,
                                  ),
                                  onRemove: () => _removeRole(assignment),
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      title: Text(
        label,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.secondary,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4.0),
        child: Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _RoleRow extends StatelessWidget {
  const _RoleRow({
    required this.label,
    required this.assignment,
    required this.isRemoving,
    required this.onRemove,
  });

  final String label;
  final UserRoleAssignment assignment;
  final bool isRemoving;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${assignment.level} - ${assignment.position}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        TextButton.icon(
          onPressed: isRemoving ? null : onRemove,
          icon: const Icon(Icons.delete_outline_rounded),
          label: Text(isRemoving ? 'Removing...' : 'Remove'),
          style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
        ),
      ],
    );
  }
}
