import 'package:flutter/material.dart';

import '../../core/models/center_info.dart';
import '../../core/models/portal_user.dart';
import '../../core/services/portal_database_service.dart';
import '../../shared/widgets/section_panel.dart';

class RoleAssignmentFormPage extends StatefulWidget {
  const RoleAssignmentFormPage({super.key});

  @override
  State<RoleAssignmentFormPage> createState() => _RoleAssignmentFormPageState();
}

class _RoleAssignmentFormPageState extends State<RoleAssignmentFormPage> {
  final _databaseService = PortalDatabaseService.instance;
  final _formKey = GlobalKey<FormState>();

  static const _roleOptions = [
    'National Admin',
    'District Admin',
    'Area Admin',
    'Local Admin',
  ];

  List<PortalUser> _users = const [];
  List<CenterInfo> _centers = const [];
  PortalUser? _selectedUser;
  String? _selectedRole;
  String? _selectedDistrict;
  String? _selectedArea;
  CenterInfo? _selectedLocal;
  bool _isLoading = true;
  bool _isAssigning = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final users = await _databaseService.getApprovedUsers();
      final centers = await _databaseService.getCenters();

      if (!mounted) {
        return;
      }

      setState(() {
        _users = users;
        _centers = centers;
        _selectedUser = users.isNotEmpty ? users.first : null;
        _selectedRole = _roleOptions.first;
        _selectedDistrict = null;
        _selectedArea = null;
        _selectedLocal = null;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load members and location references.'),
        ),
      );
    }
  }

  List<String> get _districtOptions {
    final districts = <String>[];
    final seen = <String>{};
    for (final center in _centers) {
      final district = center.district.trim();
      if (district.isEmpty || !seen.add(district)) {
        continue;
      }
      districts.add(district);
    }
    return districts;
  }

  List<String> get _areaOptions {
    if (_selectedDistrict == null) {
      return const [];
    }

    final areas = <String>[];
    final seen = <String>{};
    for (final center in _centers.where(
      (item) => item.district == _selectedDistrict,
    )) {
      final area = center.area.trim();
      if (area.isEmpty || !seen.add(area)) {
        continue;
      }
      areas.add(area);
    }
    return areas;
  }

  List<CenterInfo> get _localOptions {
    if (_selectedDistrict == null || _selectedArea == null) {
      return const [];
    }

    return _centers
        .where(
          (center) =>
              center.district == _selectedDistrict &&
              center.area == _selectedArea,
        )
        .toList();
  }

  void _onRoleChanged(String? role) {
    setState(() {
      _selectedRole = role;
      _selectedDistrict = null;
      _selectedArea = null;
      _selectedLocal = null;
    });
  }

  void _onDistrictChanged(String? district) {
    setState(() {
      _selectedDistrict = district;
      _selectedArea = null;
      _selectedLocal = null;
    });
  }

  void _onAreaChanged(String? area) {
    setState(() {
      _selectedArea = area;
      _selectedLocal = null;
    });
  }

  void _onLocalChanged(CenterInfo? local) {
    setState(() {
      _selectedLocal = local;
    });
  }

  String _buildScopedRoleLabel() {
    final role = _selectedRole ?? '';
    return switch (role) {
      'District Admin' => '$role - ${_selectedDistrict ?? ''}',
      'Area Admin' =>
        '$role - ${_selectedDistrict ?? ''} / ${_selectedArea ?? ''}',
      'Local Admin' =>
        '$role - ${_selectedDistrict ?? ''} / ${_selectedArea ?? ''} / ${_selectedLocal?.centerName ?? ''}',
      _ => role,
    };
  }

  String? _scopeValidator() {
    if (_selectedRole == 'District Admin' && _selectedDistrict == null) {
      return 'Select a district for District Admin.';
    }
    if (_selectedRole == 'Area Admin') {
      if (_selectedDistrict == null) {
        return 'Select a district for Area Admin.';
      }
      if (_selectedArea == null) {
        return 'Select an area for Area Admin.';
      }
    }
    if (_selectedRole == 'Local Admin') {
      if (_selectedDistrict == null) {
        return 'Select a district for Local Admin.';
      }
      if (_selectedArea == null) {
        return 'Select an area for Local Admin.';
      }
      if (_selectedLocal == null) {
        return 'Select a local center for Local Admin.';
      }
    }
    return null;
  }

  Future<void> _assignRole() async {
    if (!_formKey.currentState!.validate() ||
        _selectedUser == null ||
        _selectedRole == null) {
      return;
    }

    final scopeError = _scopeValidator();
    if (scopeError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(scopeError)));
      return;
    }

    final scopedRole = _buildScopedRoleLabel();

    setState(() {
      _isAssigning = true;
    });

    try {
      await _databaseService.assignRoleToUser(
        userId: _selectedUser!.id,
        level: 'Administration',
        position: scopedRole,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Assigned $scopedRole to ${_selectedUser!.fullName}.'),
        ),
      );
      Navigator.of(context).pop(true);
    } on PortalAuthException catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() {
          _isAssigning = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Assign Role')),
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
                  Text('Assign Role', style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    'Select a member and assign an admin role with scope.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  SectionPanel(
                    child: _isLoading
                        ? const SizedBox(
                            height: 220,
                            child: Center(child: CircularProgressIndicator()),
                          )
                        : Form(
                            key: _formKey,
                            child: Column(
                              children: [
                                DropdownButtonFormField<PortalUser>(
                                  initialValue: _selectedUser,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Member',
                                  ),
                                  items: _users
                                      .map(
                                        (user) => DropdownMenuItem<PortalUser>(
                                          value: user,
                                          child: Text(
                                            user.fullName,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (user) {
                                    setState(() {
                                      _selectedUser = user;
                                    });
                                  },
                                  validator: (value) {
                                    if (value == null) {
                                      return 'Select a member.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedRole,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Role',
                                  ),
                                  items: _roleOptions
                                      .map(
                                        (role) => DropdownMenuItem<String>(
                                          value: role,
                                          child: Text(role),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: _onRoleChanged,
                                  validator: (value) {
                                    if (value == null) {
                                      return 'Select a role.';
                                    }
                                    return null;
                                  },
                                ),
                                if (_selectedRole == 'District Admin' ||
                                    _selectedRole == 'Area Admin' ||
                                    _selectedRole == 'Local Admin') ...[
                                  const SizedBox(height: 12),
                                  DropdownButtonFormField<String>(
                                    key: ValueKey(
                                      'district-${_selectedDistrict ?? 'none'}-${_districtOptions.length}',
                                    ),
                                    initialValue: _selectedDistrict,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'District',
                                    ),
                                    items: _districtOptions
                                        .map(
                                          (district) =>
                                              DropdownMenuItem<String>(
                                                value: district,
                                                child: Text(district),
                                              ),
                                        )
                                        .toList(),
                                    onChanged: _onDistrictChanged,
                                    validator: (value) {
                                      if ((_selectedRole == 'District Admin' ||
                                              _selectedRole == 'Area Admin' ||
                                              _selectedRole == 'Local Admin') &&
                                          value == null) {
                                        return 'Select a district.';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                                if (_selectedRole == 'Area Admin' ||
                                    _selectedRole == 'Local Admin') ...[
                                  const SizedBox(height: 12),
                                  DropdownButtonFormField<String>(
                                    key: ValueKey(
                                      'area-${_selectedArea ?? 'none'}-${_areaOptions.length}',
                                    ),
                                    initialValue: _selectedArea,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Area',
                                    ),
                                    items: _areaOptions
                                        .map(
                                          (area) => DropdownMenuItem<String>(
                                            value: area,
                                            child: Text(area),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: _selectedDistrict == null
                                        ? null
                                        : _onAreaChanged,
                                    validator: (value) {
                                      if ((_selectedRole == 'Area Admin' ||
                                              _selectedRole == 'Local Admin') &&
                                          value == null) {
                                        return 'Select an area.';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                                if (_selectedRole == 'Local Admin') ...[
                                  const SizedBox(height: 12),
                                  DropdownButtonFormField<CenterInfo>(
                                    key: ValueKey(
                                      'local-${_selectedLocal?.centerName ?? 'none'}-${_localOptions.length}',
                                    ),
                                    initialValue: _selectedLocal,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Local',
                                    ),
                                    items: _localOptions
                                        .map(
                                          (local) =>
                                              DropdownMenuItem<CenterInfo>(
                                                value: local,
                                                child: Text(
                                                  local.centerName,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                        )
                                        .toList(),
                                    onChanged: _selectedArea == null
                                        ? null
                                        : _onLocalChanged,
                                    validator: (value) {
                                      if (_selectedRole == 'Local Admin' &&
                                          value == null) {
                                        return 'Select a local center.';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                                const SizedBox(height: 16),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: ElevatedButton(
                                    onPressed: _isAssigning
                                        ? null
                                        : _assignRole,
                                    child: Text(
                                      _isAssigning
                                          ? 'Assigning...'
                                          : 'Assign role',
                                    ),
                                  ),
                                ),
                              ],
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
  }
}
