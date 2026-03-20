import 'package:flutter/material.dart';

import '../../core/models/local_member.dart';
import '../../core/models/portal_access_scope.dart';
import '../../core/services/portal_database_service.dart';
import 'member_form_page.dart';

class MemberDetailsPage extends StatefulWidget {
  const MemberDetailsPage({super.key, required this.member});

  final LocalMember member;

  @override
  State<MemberDetailsPage> createState() => _MemberDetailsPageState();
}

class _MemberDetailsPageState extends State<MemberDetailsPage> {
  late final Future<PortalAccessScope> _scopeFuture;

  @override
  void initState() {
    super.initState();
    _scopeFuture = PortalDatabaseService.instance.getCurrentUserAccessScope();
  }

  Future<void> _openEditForm(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MemberFormPage(initialMember: widget.member),
      ),
    );

    if (saved == true && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Member Details')),
      body: DecoratedBox(
        decoration: BoxDecoration(color: colorScheme.surface),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: FutureBuilder<PortalAccessScope>(
                future: _scopeFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error loading member access: ${snapshot.error}',
                      ),
                    );
                  }

                  final scope =
                      snapshot.data ??
                      const PortalAccessScope(
                        role: PortalAccessRole.unknown,
                        designationTitle: 'No administrative role assigned',
                        designationSubtitle:
                            'Administrative access is unavailable.',
                      );
                  final canEdit =
                      scope.canManageMembers &&
                      scope.matchesMember(widget.member);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.member.fullName,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'View profile details, assignment, and membership status.',
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Personal Information',
                        style: theme.textTheme.titleLarge,
                      ),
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
                              value: widget.member.fullName,
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Date of Birth',
                              value: widget.member.dateOfBirth,
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Civil Status',
                              value: widget.member.civilStatus,
                            ),
                            const Divider(height: 1),
                            _DetailRow(label: 'Age', value: widget.member.age),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Gender',
                              value: widget.member.gender,
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Member Type',
                              value: widget.member.memberType,
                            ),
                            if (widget.member.memberType == 'New Member' &&
                                (widget.member.dateJoined?.isNotEmpty ??
                                    false)) ...[
                              const Divider(height: 1),
                              _DetailRow(
                                label: 'Date Joined',
                                value: widget.member.dateJoined!,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Contact Information',
                        style: theme.textTheme.titleLarge,
                      ),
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
                              label: 'Email',
                              value: widget.member.email,
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Contact No.',
                              value: widget.member.contactNumber,
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Address',
                              value: widget.member.address,
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Emergency Contact No.',
                              value: widget.member.emergencyContactNumber,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Church Information',
                        style: theme.textTheme.titleLarge,
                      ),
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
                              label: 'Area',
                              value: widget.member.area,
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Level / Position',
                              value:
                                  '${widget.member.primaryRole.level} - ${widget.member.primaryRole.position}',
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'District',
                              value: widget.member.district,
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Local Center',
                              value: widget.member.localCenter,
                            ),
                            const Divider(height: 1),
                            _DetailRow(
                              label: 'Local Center Address',
                              value: widget.member.localCenterAddress,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: canEdit
                              ? () => _openEditForm(context)
                              : null,
                          icon: const Icon(Icons.edit_rounded),
                          label: Text(
                            canEdit ? 'Edit Member' : 'Edit Disabled',
                          ),
                        ),
                      ),
                    ],
                  );
                },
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
        padding: const EdgeInsets.only(top: 4),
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
