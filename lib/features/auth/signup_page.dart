import 'package:flutter/material.dart';

import '../../core/models/center_info.dart';
import '../../core/models/uecfi_position.dart';
import '../../core/services/portal_database_service.dart';
import 'models/signup_role_input.dart';
import 'pending_page.dart';
import 'widgets/signup_steps/account_details_step.dart';
import 'widgets/signup_steps/assignments_step.dart';
import 'widgets/signup_steps/church_information_step.dart';
import 'widgets/signup_steps/personal_information_step.dart';
import 'widgets/signup_steps/signup_steps_config.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  static const routeName = '/signup';

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _dateOfBirthController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _localCenterAddressController = TextEditingController();
  final List<SignupRoleInput> _roles = [SignupRoleInput()];
  final _databaseService = PortalDatabaseService.instance;

  List<CenterInfo> _centers = const [];
  List<UecfiPosition> _positions = const [];
  String? _selectedDistrict;
  String? _selectedArea;
  CenterInfo? _selectedCenter;
  int _currentStep = 0;
  bool _isLoading = true;
  String? _loadError;
  bool _isSubmitting = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _loadReferenceData();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _middleNameController.dispose();
    _lastNameController.dispose();
    _dateOfBirthController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _localCenterAddressController.dispose();
    for (final role in _roles) {
      role.dispose();
    }
    super.dispose();
  }

  void _addRole() {
    setState(() {
      _roles.add(SignupRoleInput(level: _defaultLevel));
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

  Future<void> _continue() async {
    if (!_validateCurrentStep()) {
      return;
    }

    if (_currentStep != SignupStepsConfig.titles.length - 1) {
      setState(() {
        _currentStep += 1;
      });
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _databaseService.registerPendingUser(
        registration: PortalUserRegistration(
          firstName: _firstNameController.text,
          middleName: _middleNameController.text,
          lastName: _lastNameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          district: _selectedDistrict ?? '',
          area: _selectedArea ?? '',
          centerName: _selectedCenter?.centerName ?? '',
          centerAddress: _selectedCenter?.centerAddress ?? '',
          roles: _roles
              .where((role) => role.level != null && role.position != null)
              .map(
                (role) => RoleAssignmentInput(
                  level: role.level!,
                  position: role.position!,
                ),
              )
              .toList(),
        ),
      );

      if (!mounted) {
        return;
      }

      Navigator.pushReplacementNamed(context, PendingPage.routeName);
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
          _isSubmitting = false;
        });
      }
    }
  }

  void _goToPreviousStep() {
    if (_currentStep == 0) {
      Navigator.of(context).maybePop();
      return;
    }

    setState(() {
      _currentStep -= 1;
    });
  }

  bool _validateCurrentStep() {
    final state = _formKey.currentState;
    if (state == null) {
      return true;
    }
    return state.validate();
  }

  Future<void> _loadReferenceData() async {
    try {
      final centers = await _databaseService.getCenters();
      final positions = await _databaseService.getPositions();

      if (!mounted) {
        return;
      }

      final levels = _extractLevels(positions);
      setState(() {
        _centers = centers;
        _positions = positions;
        _isLoading = false;
        _loadError = null;
        for (final role in _roles) {
          role.level ??= levels.isNotEmpty ? levels.first : null;
          if (!levels.contains(role.level)) {
            role.level = levels.isNotEmpty ? levels.first : null;
          }
        }
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _loadError =
            'Unable to load church reference data from the local database.';
      });
    }
  }

  List<String> get _districtOptions {
    return _dedupe(_centers.map((center) => center.district));
  }

  List<String> get _areaOptions {
    return _dedupe(
      _centers
          .where((center) => center.district == _selectedDistrict)
          .map((center) => center.area),
    );
  }

  List<CenterInfo> get _centerOptions {
    return _centers.where((center) {
      return center.district == _selectedDistrict &&
          center.area == _selectedArea;
    }).toList();
  }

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
    setState(() {
      _selectedDistrict = value;
      _selectedArea = null;
      _selectedCenter = null;
      _localCenterAddressController.clear();
    });
  }

  void _onAreaChanged(String? value) {
    setState(() {
      _selectedArea = value;
      _selectedCenter = null;
      _localCenterAddressController.clear();
    });
  }

  void _onCenterChanged(CenterInfo? value) {
    setState(() {
      _selectedCenter = value;
      _localCenterAddressController.text = value?.centerAddress ?? '';
    });
  }

  void _onRoleLevelChanged(SignupRoleInput role, String? value) {
    final validPositions = _positionsForLevel(value);
    setState(() {
      role.level = value;
      if (!validPositions.contains(role.position)) {
        role.position = null;
      }
    });
  }

  void _onRolePositionChanged(SignupRoleInput role, String? value) {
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
    final initialDate = DateTime(now.year - 18, now.month, now.day);
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: now,
    );

    if (pickedDate == null || !mounted) {
      return;
    }

    _dateOfBirthController.text = MaterialLocalizations.of(
      context,
    ).formatMediumDate(pickedDate);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF9FAFB), Color(0xFFF2F4F7)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create account',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Set up your member profile and church assignment details step by step.',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: _buildContent(theme),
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

  Widget _buildContent(ThemeData theme) {
    if (_isLoading) {
      return const SizedBox(
        height: 320,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return SizedBox(
        height: 320,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loadError!, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _loadError = null;
                  });
                  _loadReferenceData();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Step ${_currentStep + 1} of ${SignupStepsConfig.titles.length}',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                SignupStepsConfig.titles[_currentStep],
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                SignupStepsConfig.descriptions[_currentStep],
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: _buildStepBody(),
              ),
              const SizedBox(height: 28),
              LayoutBuilder(
                builder: (context, constraints) {
                  final backButton = OutlinedButton(
                    onPressed: _isSubmitting ? null : _goToPreviousStep,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(140, 58),
                      side: const BorderSide(color: Color(0xFFE5E7EB)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: Text(_currentStep == 0 ? 'Back' : 'Previous'),
                  );

                  final nextButton = ElevatedButton(
                    onPressed: _isSubmitting ? null : _continue,
                    child: Text(
                      _currentStep == SignupStepsConfig.titles.length - 1
                          ? (_isSubmitting ? 'Creating account...' : 'Continue')
                          : 'Next step',
                    ),
                  );

                  if (constraints.maxWidth < 640) {
                    return Column(
                      children: [
                        SizedBox(width: double.infinity, child: nextButton),
                        const SizedBox(height: 12),
                        SizedBox(width: double.infinity, child: backButton),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: backButton),
                      const SizedBox(width: 16),
                      Expanded(child: nextButton),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepBody() {
    switch (_currentStep) {
      case 0:
        return PersonalInformationStep(
          firstNameController: _firstNameController,
          middleNameController: _middleNameController,
          lastNameController: _lastNameController,
          dateOfBirthController: _dateOfBirthController,
          requiredValidator: _requiredValidator,
          onPickDateOfBirth: _pickDateOfBirth,
        );
      case 1:
        return AccountDetailsStep(
          emailController: _emailController,
          passwordController: _passwordController,
          obscurePassword: _obscurePassword,
          requiredValidator: _requiredValidator,
          onToggleObscurePassword: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
        );
      case 2:
        return ChurchInformationStep(
          selectedDistrict: _selectedDistrict,
          selectedArea: _selectedArea,
          selectedCenter: _selectedCenter,
          districtOptions: _districtOptions,
          areaOptions: _areaOptions,
          centerOptions: _centerOptions,
          localCenterAddressController: _localCenterAddressController,
          onDistrictChanged: _onDistrictChanged,
          onAreaChanged: _onAreaChanged,
          onCenterChanged: _onCenterChanged,
          districtValidator: _selectionValidator('Select a district.'),
          areaValidator: _selectionValidator('Select an area.'),
          centerValidator: _selectionValidator('Select a local center.'),
        );
      case 3:
        return AssignmentsStep(
          roles: _roles,
          levelOptions: _levelOptions,
          positionsForLevel: _positionsForLevel,
          onRemoveRole: _removeRole,
          onRoleLevelChanged: _onRoleLevelChanged,
          onRolePositionChanged: _onRolePositionChanged,
          onAddRole: _addRole,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required.';
    }
    return null;
  }

  String? Function(T?) _selectionValidator<T>(String message) {
    return (value) {
      if (value == null) {
        return message;
      }
      return null;
    };
  }
}
