import 'package:flutter/material.dart';

import '../../models/signup_role_input.dart';
import 'signup_dropdown_field.dart';
import 'step_section.dart';

class AssignmentsStep extends StatelessWidget {
  const AssignmentsStep({
    super.key,
    required this.roles,
    required this.levelOptions,
    required this.positionsForLevel,
    required this.onRemoveRole,
    required this.onRoleLevelChanged,
    required this.onRolePositionChanged,
    required this.onAddRole,
  });

  final List<SignupRoleInput> roles;
  final List<String> levelOptions;
  final List<String> Function(String? level) positionsForLevel;
  final ValueChanged<int> onRemoveRole;
  final void Function(SignupRoleInput role, String? value) onRoleLevelChanged;
  final void Function(SignupRoleInput role, String? value)
  onRolePositionChanged;
  final VoidCallback onAddRole;

  @override
  Widget build(BuildContext context) {
    return StepSection(
      sectionKey: const ValueKey('roles-step'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < roles.length; index++) ...[
            _RoleRow(
              role: roles[index],
              levelOptions: levelOptions,
              positionOptions: positionsForLevel(roles[index].level),
              canRemove: roles.length > 1,
              onRemove: () => onRemoveRole(index),
              onLevelChanged: (value) =>
                  onRoleLevelChanged(roles[index], value),
              onPositionChanged: (value) =>
                  onRolePositionChanged(roles[index], value),
            ),
            const SizedBox(height: 14),
          ],
          TextButton.icon(
            onPressed: levelOptions.isEmpty ? null : onAddRole,
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Add another position'),
          ),
        ],
      ),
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

  final SignupRoleInput role;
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
        final levelField = SignupDropdownField<String>(
          fieldKey: ValueKey('role-level-${role.level}-${levelOptions.length}'),
          decoration: const InputDecoration(labelText: 'Level'),
          label: 'Level',
          value: role.level,
          items: levelOptions,
          itemLabel: (value) => value,
          onChanged: onLevelChanged,
          validator: (value) => value == null ? 'Select a level.' : null,
        );

        final positionField = SignupDropdownField<String>(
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
