import 'package:flutter/material.dart';

import 'adaptive_fields.dart';
import 'step_section.dart';

class PersonalInformationStep extends StatelessWidget {
  const PersonalInformationStep({
    super.key,
    required this.firstNameController,
    required this.middleNameController,
    required this.lastNameController,
    required this.dateOfBirthController,
    required this.requiredValidator,
    required this.onPickDateOfBirth,
  });

  final TextEditingController firstNameController;
  final TextEditingController middleNameController;
  final TextEditingController lastNameController;
  final TextEditingController dateOfBirthController;
  final String? Function(String?) requiredValidator;
  final VoidCallback onPickDateOfBirth;

  @override
  Widget build(BuildContext context) {
    return StepSection(
      sectionKey: const ValueKey('personal-step'),
      child: Column(
        children: [
          AdaptiveFields(
            children: [
              TextFormField(
                controller: firstNameController,
                decoration: const InputDecoration(labelText: 'First name'),
                validator: requiredValidator,
              ),
              TextFormField(
                controller: middleNameController,
                decoration: const InputDecoration(labelText: 'Middle name'),
                validator: requiredValidator,
              ),
              TextFormField(
                controller: lastNameController,
                decoration: const InputDecoration(labelText: 'Last name'),
                validator: requiredValidator,
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: dateOfBirthController,
            readOnly: true,
            onTap: onPickDateOfBirth,
            decoration: const InputDecoration(
              labelText: 'Date of birth',
              hintText: 'Select date of birth',
              suffixIcon: Icon(Icons.calendar_month_rounded),
            ),
            validator: requiredValidator,
          ),
        ],
      ),
    );
  }
}
