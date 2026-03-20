import 'package:flutter/material.dart';

import '../../core/models/local_member.dart';
import '../../core/models/portal_access_scope.dart';
import '../../core/services/portal_database_service.dart';
import 'member_details_page.dart';
import 'member_form_page.dart';

class MembersPage extends StatefulWidget {
  const MembersPage({super.key});

  @override
  State<MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends State<MembersPage> {
  String _selectedFilter = 'All members';
  String _searchQuery = '';
  late Future<List<LocalMember>> _membersFuture;
  late Future<PortalAccessScope> _scopeFuture;

  @override
  void initState() {
    super.initState();
    _loadMembers();
    _scopeFuture = PortalDatabaseService.instance.getCurrentUserAccessScope();
  }

  void _loadMembers() {
    _membersFuture = _fetchMembers();
  }

  Future<List<LocalMember>> _fetchMembers() {
    return PortalDatabaseService.instance.getVisibleLocalMembers();
  }

  Future<void> _openAddMemberForm(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const MemberFormPage()),
    );

    if (saved == true && mounted) {
      setState(_loadMembers);
    }
  }

  Future<void> _openMemberDetails(
    BuildContext context,
    LocalMember member,
  ) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MemberDetailsPage(member: member),
      ),
    );

    if (saved == true && mounted) {
      setState(_loadMembers);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(color: theme.colorScheme.surface),
      child: FutureBuilder<PortalAccessScope>(
        future: _scopeFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading member access: ${snapshot.error}'),
            );
          }

          final scope =
              snapshot.data ??
              const PortalAccessScope(
                role: PortalAccessRole.unknown,
                designationTitle: 'No administrative role assigned',
                designationSubtitle: 'Administrative access is unavailable.',
              );

          return FutureBuilder<List<LocalMember>>(
            future: _membersFuture,
            builder: (context, membersSnapshot) {
              if (membersSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (membersSnapshot.hasError) {
                return Center(
                  child: Text(
                    'Error loading members: ${membersSnapshot.error}',
                  ),
                );
              }

              final allMembers = membersSnapshot.data ?? [];
              final displayedMembers = allMembers.where((m) {
                if (_selectedFilter != 'All members') {
                  if (_selectedFilter == 'New members' &&
                      m.memberType != 'New Member') {
                    return false;
                  }
                  if (_selectedFilter == 'Old members' &&
                      m.memberType != 'Old Member') {
                    return false;
                  }
                }
                if (_searchQuery.isNotEmpty) {
                  final sq = _searchQuery.toLowerCase();
                  return m.fullName.toLowerCase().contains(sq) ||
                      m.email.toLowerCase().contains(sq) ||
                      m.localCenter.toLowerCase().contains(sq);
                }
                return true;
              }).toList();

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 120),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Members', style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 8),
                        Text(
                          'Track membership records, center assignment, and approval status.',
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                        Card(
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          color: const Color(0xFFF8FAFC),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            title: Text(
                              scope.designationTitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(scope.designationSubtitle),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        _MemberToolbar(
                          onAddNewMember: scope.canManageMembers
                              ? () => _openAddMemberForm(context)
                              : null,
                          selectedFilter: _selectedFilter,
                          onFilterChanged: (filter) {
                            setState(() {
                              _selectedFilter = filter;
                            });
                          },
                          onSearchChanged: (query) {
                            setState(() {
                              _searchQuery = query;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Showing ${displayedMembers.length} members',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        Card(
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          child: displayedMembers.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.all(32.0),
                                  child: Center(
                                    child: Text('No members found.'),
                                  ),
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: displayedMembers.length,
                                  separatorBuilder: (_, _) =>
                                      const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final member = displayedMembers[index];
                                    return _MemberTile(
                                      member: member,
                                      onTap: () =>
                                          _openMemberDetails(context, member),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _MemberToolbar extends StatelessWidget {
  const _MemberToolbar({
    required this.onAddNewMember,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.onSearchChanged,
  });

  final VoidCallback? onAddNewMember;
  final String selectedFilter;
  final ValueChanged<String> onFilterChanged;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    final searchWithFilter = Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: onSearchChanged,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search members',
            ),
          ),
        ),
        const SizedBox(width: 10),
        PopupMenuButton<String>(
          tooltip: 'Filter members',
          icon: const Icon(Icons.tune_rounded),
          initialValue: selectedFilter,
          onSelected: onFilterChanged,
          itemBuilder: (context) {
            return const [
              PopupMenuItem(value: 'All members', child: Text('All members')),
              PopupMenuItem(value: 'New members', child: Text('New members')),
              PopupMenuItem(value: 'Old members', child: Text('Old members')),
            ];
          },
        ),
      ],
    );

    final addButton = ElevatedButton.icon(
      onPressed: onAddNewMember,
      icon: const Icon(Icons.person_add_alt_1_rounded),
      label: Text(
        onAddNewMember == null ? 'Add Member Disabled' : 'Add New Member',
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [addButton, const SizedBox(height: 12), searchWithFilter],
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member, required this.onTap});

  final LocalMember member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final badgeColor = switch (member.memberType) {
      'New Member' => colorScheme.secondaryContainer,
      'Old Member' => colorScheme.primaryContainer,
      _ => colorScheme.surfaceContainerHighest,
    };

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      title: Text(
        member.fullName,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          '${member.primaryRole.position} • ${member.localCenter}',
          style: theme.textTheme.bodyMedium,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(member.memberType),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
