import 'package:flutter/material.dart';

import '../../core/models/center_info.dart';
import '../../core/models/local_member.dart';
import '../../core/models/portal_access_scope.dart';
import '../../core/models/uecfi_position.dart';
import '../../core/services/portal_database_service.dart';
import '../../shared/widgets/section_panel.dart';

class MemberFormPage extends StatefulWidget {
  const MemberFormPage({super.key, this.initialMember});

  final LocalMember? initialMember;

  @override
  State<MemberFormPage> createState() => _MemberFormPageState();
}

class _MemberFormPageState extends State<MemberFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _middleNameController;
  late final TextEditingController _surnameController;
  late final TextEditingController _dateOfBirthController;
  late final TextEditingController _civilStatusController;
  late final TextEditingController _ageController;
  late final TextEditingController _genderController;
  late final TextEditingController _emailController;
  late final TextEditingController _contactNumberController;
  late final TextEditingController _addressController;
  late final TextEditingController _emergencyContactNumberController;
  late final TextEditingController _localCenterAddressController;
  late final TextEditingController _dateJoinedController;
  final _databaseService = PortalDatabaseService.instance;
  final List<_ChurchRoleInput> _roles = [];

  List<CenterInfo> _centers = const [];
  List<UecfiPosition> _positions = const [];
  PortalAccessScope _accessScope = const PortalAccessScope(
    role: PortalAccessRole.unknown,
    designationTitle: 'No administrative role assigned',
    designationSubtitle: 'Administrative access is unavailable.',
  );
  String? _selectedDistrict;
  String? _selectedArea;
  CenterInfo? _selectedCenter;
  String? _selectedCivilStatus;
  String? _selectedGender;
  bool _isReferenceLoading = true;
  String? _loadError;
  bool _isSaving = false;
  late String _memberType;

  static const _memberTypeOptions = ['New Member', 'Old Member'];
  static const _civilStatusOptions = [
    'Single',
    'Married',
    'Widowed',
    'Separated',
    'Divorced',
  ];
  static const _genderOptions = ['Male', 'Female'];

  @override
  void initState() {
    super.initState();
    final initialMember = widget.initialMember;
    final nameParts = (initialMember?.fullName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final firstName = nameParts.isNotEmpty ? nameParts.first : '';
    final surname = nameParts.length > 1 ? nameParts.last : '';
    final middleName = nameParts.length > 2
        ? nameParts.sublist(1, nameParts.length - 1).join(' ')
        : '';

    _firstNameController = TextEditingController(text: firstName);
    _middleNameController = TextEditingController(text: middleName);
    _surnameController = TextEditingController(text: surname);
    _dateOfBirthController = TextEditingController(
      text: initialMember?.dateOfBirth ?? '',
    );
    _civilStatusController = TextEditingController(
      text: initialMember?.civilStatus ?? '',
    );
    _ageController = TextEditingController(text: initialMember?.age ?? '');
    _genderController = TextEditingController(
      text: initialMember?.gender ?? '',
    );
    _emailController = TextEditingController(text: initialMember?.email ?? '');
    _contactNumberController = TextEditingController(
      text: initialMember?.contactNumber ?? '',
    );
    _addressController = TextEditingController(
      text: initialMember?.address ?? '',
    );
    _emergencyContactNumberController = TextEditingController(
      text: initialMember?.emergencyContactNumber ?? '',
    );
    _localCenterAddressController = TextEditingController(
      text: initialMember?.localCenterAddress ?? '',
    );
    _dateJoinedController = TextEditingController(
      text: initialMember?.dateJoined ?? '',
    );
    _selectedCivilStatus =
        _civilStatusOptions.contains(initialMember?.civilStatus)
        ? initialMember?.civilStatus
        : null;
    _selectedGender = _genderOptions.contains(initialMember?.gender)
        ? initialMember?.gender
        : null;
    _memberType = _memberTypeOptions.contains(initialMember?.memberType)
        ? initialMember!.memberType
        : _memberTypeOptions.last;
    if (initialMember != null && initialMember.roles.isNotEmpty) {
      _roles.addAll(
        initialMember.roles.map(
          (role) =>
              _ChurchRoleInput(level: role.level, position: role.position),
        ),
      );
    } else {
      _roles.add(_ChurchRoleInput());
    }
    _loadReferenceData();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _middleNameController.dispose();
    _surnameController.dispose();
    _dateOfBirthController.dispose();
    _civilStatusController.dispose();
    _ageController.dispose();
    _genderController.dispose();
    _emailController.dispose();
    _contactNumberController.dispose();
    _addressController.dispose();
    _emergencyContactNumberController.dispose();
    _localCenterAddressController.dispose();
    _dateJoinedController.dispose();
    for (final role in _roles) {
      role.dispose();
    }
    super.dispose();
  }

  Future<void> _loadReferenceData() async {
    try {
      final centers = await _databaseService.getCenters();
      final positions = await _databaseService.getPositions();
      final accessScope = await _databaseService.getCurrentUserAccessScope();

      if (!mounted) {
        return;
      }

      _centers = centers;
      _positions = positions;
      _accessScope = accessScope;

      final districts = _districtOptions;
      if (_isDistrictLocked) {
        _selectedDistrict = _lockedDistrict;
      } else if (widget.initialMember?.district != null &&
          districts.contains(widget.initialMember!.district)) {
        _selectedDistrict = widget.initialMember!.district;
      }

      final areas = _areaOptions;
      if (_isAreaLocked) {
        _selectedArea = _lockedArea;
      } else if (widget.initialMember?.area != null &&
          areas.contains(widget.initialMember!.area)) {
        _selectedArea = widget.initialMember!.area;
      }

      final centersForSelection = _centerOptions;
      if (_isLocalCenterLocked) {
        for (final center in centersForSelection) {
          if (center.centerName == _lockedLocalCenter) {
            _selectedCenter = center;
            break;
          }
        }
      } else if (widget.initialMember?.localCenter != null) {
        for (final center in centersForSelection) {
          if (center.centerName == widget.initialMember!.localCenter) {
            _selectedCenter = center;
            break;
          }
        }
      }

      _localCenterAddressController.text =
          _selectedCenter?.centerAddress ??
          (widget.initialMember?.localCenterAddress ?? '');

      if ((_isLocalCenterLocked || _isAreaLocked || _isDistrictLocked) &&
          _selectedDistrict == null &&
          _lockedDistrict.isNotEmpty) {
        throw const PortalAuthException(
          'Your admin scope could not be matched to the local database reference list.',
        );
      }

      final levels = _levelOptions;
      final initialRole = _roles.first;
      if (initialRole.level != null && levels.contains(initialRole.level)) {
        initialRole.level = initialRole.level;
      } else if (levels.isNotEmpty) {
        initialRole.level = levels.first;
      }

      final validPositions = _positionsForLevel(initialRole.level);
      if (initialRole.position != null &&
          validPositions.contains(initialRole.position)) {
        initialRole.position = initialRole.position;
      }

      for (final role in _roles.skip(1)) {
        if (role.level == null && levels.isNotEmpty) {
          role.level = levels.first;
        }
      }

      setState(() {
        _isReferenceLoading = false;
        _loadError = null;
      });
    } on PortalAuthException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isReferenceLoading = false;
        _loadError = error.message;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isReferenceLoading = false;
        _loadError =
            'Unable to load church reference data from the local database.';
      });
    }
  }

  List<String> get _districtOptions {
    final allDistricts = _dedupe(_centers.map((center) => center.district));
    if (_isDistrictLocked) {
      return allDistricts
          .where((district) => district == _lockedDistrict)
          .toList();
    }
    return allDistricts;
  }

  List<String> get _areaOptions {
    return _dedupe(
      _centers
          .where((center) => center.district == _selectedDistrict)
          .where((center) => !_isAreaLocked || center.area == _lockedArea)
          .map((center) => center.area),
    );
  }

  List<CenterInfo> get _centerOptions {
    return _centers.where((center) {
      return center.district == _selectedDistrict &&
          center.area == _selectedArea &&
          (!_isLocalCenterLocked || center.centerName == _lockedLocalCenter);
    }).toList();
  }

  bool get _isDistrictLocked =>
      _accessScope.role == PortalAccessRole.districtAdmin ||
      _accessScope.role == PortalAccessRole.areaAdmin ||
      _accessScope.role == PortalAccessRole.localAdmin;

  bool get _isAreaLocked =>
      _accessScope.role == PortalAccessRole.areaAdmin ||
      _accessScope.role == PortalAccessRole.localAdmin;

  bool get _isLocalCenterLocked =>
      _accessScope.role == PortalAccessRole.localAdmin;

  String get _lockedDistrict => _accessScope.district.trim();

  String get _lockedArea => _accessScope.area.trim();

  String get _lockedLocalCenter => _accessScope.localCenter.trim();

  List<String> get _levelOptions {
    return _extractLevels(_positions);
  }

  List<String> _positionsForLevel(String? level) {
    if (level == null || level.isEmpty) {
      return const [];
    }

    return _dedupe(
      _positions
          .where((entry) => entry.level == level)
          .map((entry) => entry.position),
    );
  }

  String? get _defaultLevel {
    final levels = _levelOptions;
    if (levels.isEmpty) {
      return null;
    }
    return levels.first;
  }

  void _onDistrictChanged(String? value) {
    if (_isDistrictLocked) {
      return;
    }
    setState(() {
      _selectedDistrict = value;
      _selectedArea = null;
      _selectedCenter = null;
      _localCenterAddressController.clear();
    });
  }

  void _onAreaChanged(String? value) {
    if (_isAreaLocked) {
      return;
    }
    setState(() {
      _selectedArea = value;
      _selectedCenter = null;
      _localCenterAddressController.clear();
    });
  }

  void _onCenterChanged(CenterInfo? value) {
    if (_isLocalCenterLocked) {
      return;
    }
    setState(() {
      _selectedCenter = value;
      _localCenterAddressController.text = value?.centerAddress ?? '';
    });
  }

  void _addRole() {
    setState(() {
      _roles.add(_ChurchRoleInput(level: _defaultLevel));
    });
  }

  void _removeRole(int index) {
    if (_roles.length == 1) {
      return;
    }

    setState(() {
      final role = _roles.removeAt(index);
      role.dispose();
    });
  }

  void _onRoleLevelChanged(_ChurchRoleInput role, String? value) {
    final validPositions = _positionsForLevel(value);
    setState(() {
      role.level = value;
      if (!validPositions.contains(role.position)) {
        role.position = null;
      }
    });
  }

  void _onRolePositionChanged(_ChurchRoleInput role, String? value) {
    setState(() {
      role.position = value;
    });
  }

  List<String> _dedupe(Iterable<String> values) {
    final result = <String>[];
    final seen = <String>{};
    for (final value in values) {
      final trimmed = value.trim();
      if (trimmed.isEmpty || !seen.add(trimmed)) {
        continue;
      }
      result.add(trimmed);
    }
    return result;
  }

  List<String> _extractLevels(List<UecfiPosition> values) {
    return _dedupe(values.map((entry) => entry.level));
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );

    if (pickedDate == null || !mounted) {
      return;
    }

    _dateOfBirthController.text = MaterialLocalizations.of(
      context,
    ).formatMediumDate(pickedDate);
    _ageController.text = _calculateAgeFromDate(pickedDate).toString();
  }

  int _calculateAgeFromDate(DateTime dateOfBirth) {
    final now = DateTime.now();
    var age = now.year - dateOfBirth.year;
    final hasHadBirthdayThisYear =
        now.month > dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day >= dateOfBirth.day);
    if (!hasHadBirthdayThisYear) {
      age -= 1;
    }
    return age < 0 ? 0 : age;
  }

  String? Function(T?) _selectionValidator<T>(String message) {
    return (value) {
      if (value == null) {
        return message;
      }
      return null;
    };
  }

  Future<void> _saveMember() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDistrict == null ||
        _selectedArea == null ||
        _selectedCenter == null) {
      return;
    }

    final roles = _roles
        .map(
          (role) => RoleAssignmentInput(
            level: role.level ?? '',
            position: role.position ?? '',
          ),
        )
        .toList();

    setState(() {
      _isSaving = true;
    });

    try {
      if (widget.initialMember == null) {
        await _databaseService.createLocalMember(
          firstName: _firstNameController.text,
          middleName: _middleNameController.text,
          lastName: _surnameController.text,
          dateOfBirth: _dateOfBirthController.text,
          civilStatus: _civilStatusController.text,
          age: _ageController.text,
          gender: _genderController.text,
          email: _emailController.text,
          contactNumber: _contactNumberController.text,
          address: _addressController.text,
          emergencyContactNumber: _emergencyContactNumberController.text,
          district: _selectedDistrict!,
          area: _selectedArea!,
          localCenter: _selectedCenter!.centerName,
          localCenterAddress: _localCenterAddressController.text,
          roles: roles,
          memberType: _memberType,
          dateJoined: _memberType == 'New Member'
              ? _dateJoinedController.text
              : null,
        );
      } else {
        await _databaseService.updateLocalMember(
          memberId: widget.initialMember!.id,
          firstName: _firstNameController.text,
          middleName: _middleNameController.text,
          lastName: _surnameController.text,
          dateOfBirth: _dateOfBirthController.text,
          civilStatus: _civilStatusController.text,
          age: _ageController.text,
          gender: _genderController.text,
          email: _emailController.text,
          contactNumber: _contactNumberController.text,
          address: _addressController.text,
          emergencyContactNumber: _emergencyContactNumberController.text,
          district: _selectedDistrict!,
          area: _selectedArea!,
          localCenter: _selectedCenter!.centerName,
          localCenterAddress: _localCenterAddressController.text,
          roles: roles,
          memberType: _memberType,
          dateJoined: _memberType == 'New Member'
              ? _dateJoinedController.text
              : null,
        );
      }

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Member profile saved.')));
      Navigator.of(context).pop(true);
    } on PortalAuthException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to save member.')));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.initialMember != null;
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Member' : 'Add New Member')),
      body: DecoratedBox(
        decoration: BoxDecoration(color: colorScheme.surface),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEditing ? 'Update Member' : 'Register New Member',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Complete the form below to save member information.',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Personal Information',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    SectionPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _AdaptiveFields(
                            children: [
                              TextFormField(
                                controller: _firstNameController,
                                decoration: const InputDecoration(
                                  labelText: 'First Name',
                                  hintText: 'Enter first name',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter first name.';
                                  }
                                  return null;
                                },
                              ),
                              TextFormField(
                                controller: _middleNameController,
                                decoration: const InputDecoration(
                                  labelText: 'Middle Name',
                                  hintText: 'Enter middle name',
                                ),
                              ),
                              TextFormField(
                                controller: _surnameController,
                                decoration: const InputDecoration(
                                  labelText: 'Surname',
                                  hintText: 'Enter surname',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter surname.';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _dateOfBirthController,
                            readOnly: true,
                            onTap: _pickDateOfBirth,
                            decoration: const InputDecoration(
                              labelText: 'Date of Birth',
                              hintText: 'Select date of birth',
                              suffixIcon: Icon(Icons.calendar_month_rounded),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter date of birth.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCivilStatus,
                            decoration: const InputDecoration(
                              labelText: 'Civil Status',
                            ),
                            items: _civilStatusOptions
                                .map(
                                  (status) => DropdownMenuItem<String>(
                                    value: status,
                                    child: Text(status),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedCivilStatus = value;
                                _civilStatusController.text = value ?? '';
                              });
                            },
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter civil status.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _ageController,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'Age',
                              hintText: 'Auto-calculated from date of birth',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter age.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedGender,
                            decoration: const InputDecoration(
                              labelText: 'Gender',
                            ),
                            items: _genderOptions
                                .map(
                                  (gender) => DropdownMenuItem<String>(
                                    value: gender,
                                    child: Text(gender),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedGender = value;
                                _genderController.text = value ?? '';
                              });
                            },
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter gender.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Contact Information',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    SectionPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              hintText: 'member@uecfi.org',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter email.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _contactNumberController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Contact No.',
                              hintText: 'Enter contact number',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter contact number.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _addressController,
                            decoration: const InputDecoration(
                              labelText: 'Address',
                              hintText: 'Enter complete address',
                            ),
                            maxLines: 2,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter address.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _emergencyContactNumberController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Emergency Contact No.',
                              hintText: 'Enter emergency contact number',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter emergency contact number.';
                              }
                              return null;
                            },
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
                    SectionPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isReferenceLoading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (_loadError != null)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _loadError!,
                                  style: theme.textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 10),
                                ElevatedButton(
                                  onPressed: () {
                                    setState(() {
                                      _isReferenceLoading = true;
                                      _loadError = null;
                                    });
                                    _loadReferenceData();
                                  },
                                  child: const Text('Retry'),
                                ),
                              ],
                            )
                          else ...[
                            _AdaptiveFields(
                              children: [
                                _DropdownField<String>(
                                  fieldKey: ValueKey(
                                    'district-$_selectedDistrict-${_districtOptions.length}',
                                  ),
                                  label: 'District',
                                  value: _selectedDistrict,
                                  items: _districtOptions,
                                  itemLabel: (value) => value,
                                  onChanged: _isDistrictLocked
                                      ? null
                                      : _onDistrictChanged,
                                  validator: _selectionValidator(
                                    'Select a district.',
                                  ),
                                ),
                                _DropdownField<String>(
                                  fieldKey: ValueKey(
                                    'area-$_selectedArea-${_areaOptions.length}',
                                  ),
                                  label: 'Area',
                                  value: _selectedArea,
                                  items: _areaOptions,
                                  itemLabel: (value) => value,
                                  onChanged:
                                      _selectedDistrict == null || _isAreaLocked
                                      ? null
                                      : _onAreaChanged,
                                  validator: _selectionValidator(
                                    'Select an area.',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _DropdownField<CenterInfo>(
                              fieldKey: ValueKey(
                                'center-${_selectedCenter?.centerName ?? 'none'}-${_centerOptions.length}',
                              ),
                              label: 'Local center name',
                              value: _selectedCenter,
                              items: _centerOptions,
                              itemLabel: (center) => center.centerName,
                              onChanged:
                                  _selectedArea == null || _isLocalCenterLocked
                                  ? null
                                  : _onCenterChanged,
                              validator: _selectionValidator(
                                'Select a local center.',
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _localCenterAddressController,
                              readOnly: true,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Local center address',
                              ),
                              validator: (value) {
                                if (_selectedCenter == null) {
                                  return 'Select a local center first.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            for (
                              var index = 0;
                              index < _roles.length;
                              index++
                            ) ...[
                              _RoleRow(
                                role: _roles[index],
                                levelOptions: _levelOptions,
                                positionOptions: _positionsForLevel(
                                  _roles[index].level,
                                ),
                                canRemove: _roles.length > 1,
                                onRemove: () => _removeRole(index),
                                onLevelChanged: (value) =>
                                    _onRoleLevelChanged(_roles[index], value),
                                onPositionChanged: (value) =>
                                    _onRolePositionChanged(
                                      _roles[index],
                                      value,
                                    ),
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextButton.icon(
                              onPressed: _levelOptions.isEmpty
                                  ? null
                                  : _addRole,
                              icon: const Icon(Icons.add_circle_outline),
                              label: const Text('Add another position'),
                            ),
                            const SizedBox(height: 14),
                          ],
                          DropdownButtonFormField<String>(
                            initialValue: _memberType,
                            decoration: const InputDecoration(
                              labelText: 'Member Type',
                            ),
                            items: _memberTypeOptions
                                .map(
                                  (type) => DropdownMenuItem<String>(
                                    value: type,
                                    child: Text(type),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value == null) {
                                return;
                              }
                              setState(() {
                                _memberType = value;
                                if (_memberType != 'New Member') {
                                  _dateJoinedController.clear();
                                }
                              });
                            },
                          ),
                          if (_memberType == 'New Member') ...[
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _dateJoinedController,
                              decoration: const InputDecoration(
                                labelText: 'Date Joined',
                                hintText: 'e.g. March 18, 2026',
                              ),
                              validator: (value) {
                                if (_memberType == 'New Member' &&
                                    (value == null || value.trim().isEmpty)) {
                                  return 'Please enter date joined for new members.';
                                }
                                return null;
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveMember,
                        icon: const Icon(Icons.save_rounded),
                        label: Text(
                          _isSaving
                              ? 'Saving...'
                              : (isEditing ? 'Save Changes' : 'Save Member'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdaptiveFields extends StatelessWidget {
  const _AdaptiveFields({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 640) {
          return Column(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                children[index],
                if (index != children.length - 1) const SizedBox(height: 16),
              ],
            ],
          );
        }

        return Row(
          children: [
            for (var index = 0; index < children.length; index++) ...[
              Expanded(child: children[index]),
              if (index != children.length - 1) const SizedBox(width: 16),
            ],
          ],
        );
      },
    );
  }
}

class _RoleRow extends StatelessWidget {
  const _RoleRow({
    required this.role,
    required this.levelOptions,
    required this.positionOptions,
    required this.canRemove,
    required this.onRemove,
    required this.onLevelChanged,
    required this.onPositionChanged,
  });

  final _ChurchRoleInput role;
  final List<String> levelOptions;
  final List<String> positionOptions;
  final bool canRemove;
  final VoidCallback onRemove;
  final ValueChanged<String?> onLevelChanged;
  final ValueChanged<String?> onPositionChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final levelField = _DropdownField<String>(
          fieldKey: ValueKey('role-level-${role.level}-${levelOptions.length}'),
          decoration: const InputDecoration(labelText: 'Level'),
          label: 'Level',
          value: role.level,
          items: levelOptions,
          itemLabel: (value) => value,
          onChanged: onLevelChanged,
          validator: (value) => value == null ? 'Select a level.' : null,
        );

        final positionField = _DropdownField<String>(
          fieldKey: ValueKey(
            'role-position-${role.position}-${positionOptions.length}',
          ),
          decoration: InputDecoration(
            labelText: 'Position',
            suffixIcon: canRemove
                ? IconButton(onPressed: onRemove, icon: const Icon(Icons.close))
                : null,
          ),
          label: 'Position',
          value: role.position,
          items: positionOptions,
          itemLabel: (value) => value,
          onChanged: role.level == null ? null : onPositionChanged,
          validator: (value) => value == null ? 'Select a position.' : null,
        );

        if (constraints.maxWidth < 640) {
          return Column(
            children: [levelField, const SizedBox(height: 16), positionField],
          );
        }

        return Row(
          children: [
            Expanded(child: levelField),
            const SizedBox(width: 16),
            Expanded(child: positionField),
          ],
        );
      },
    );
  }
}

class _ChurchRoleInput {
  _ChurchRoleInput({this.level, this.position});

  String? level;
  String? position;

  void dispose() {}
}

class _DropdownField<T> extends StatelessWidget {
  const _DropdownField({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    required this.validator,
    this.decoration,
  });

  final Key fieldKey;
  final String label;
  final T? value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T?>? onChanged;
  final String? Function(T?) validator;
  final InputDecoration? decoration;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      key: fieldKey,
      initialValue: value,
      decoration: decoration ?? InputDecoration(labelText: label),
      items: items
          .map(
            (item) => DropdownMenuItem<T>(
              value: item,
              child: Text(itemLabel(item), overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: onChanged,
      validator: validator,
      isExpanded: true,
    );
  }
}
