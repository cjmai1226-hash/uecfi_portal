import 'package:flutter/material.dart';

import '../../../../core/models/center_info.dart';
import 'adaptive_fields.dart';
import 'signup_dropdown_field.dart';
import 'step_section.dart';

class ChurchInformationStep extends StatelessWidget {
  const ChurchInformationStep({
    super.key,
    required this.selectedDistrict,
    required this.selectedArea,
    required this.selectedCenter,
    required this.districtOptions,
    required this.areaOptions,
    required this.centerOptions,
    required this.localCenterAddressController,
    required this.onDistrictChanged,
    required this.onAreaChanged,
    required this.onCenterChanged,
    required this.districtValidator,
    required this.areaValidator,
    required this.centerValidator,
  });

  final String? selectedDistrict;
  final String? selectedArea;
  final CenterInfo? selectedCenter;
  final List<String> districtOptions;
  final List<String> areaOptions;
  final List<CenterInfo> centerOptions;
  final TextEditingController localCenterAddressController;
  final ValueChanged<String?> onDistrictChanged;
  final ValueChanged<String?> onAreaChanged;
  final ValueChanged<CenterInfo?> onCenterChanged;
  final String? Function(String?) districtValidator;
  final String? Function(String?) areaValidator;
  final String? Function(CenterInfo?) centerValidator;

  @override
  Widget build(BuildContext context) {
    return StepSection(
      sectionKey: const ValueKey('church-step'),
      child: Column(
        children: [
          AdaptiveFields(
            children: [
              SignupDropdownField<String>(
                fieldKey: ValueKey(
                  'district-$selectedDistrict-${districtOptions.length}',
                ),
                label: 'District',
                value: selectedDistrict,
                items: districtOptions,
                itemLabel: (value) => value,
                onChanged: onDistrictChanged,
                validator: districtValidator,
              ),
              SignupDropdownField<String>(
                fieldKey: ValueKey('area-$selectedArea-${areaOptions.length}'),
                label: 'Area',
                value: selectedArea,
                items: areaOptions,
                itemLabel: (value) => value,
                onChanged: selectedDistrict == null ? null : onAreaChanged,
                validator: areaValidator,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SignupDropdownField<CenterInfo>(
            fieldKey: ValueKey(
              'center-${selectedCenter?.centerName ?? 'none'}-${centerOptions.length}',
            ),
            label: 'Local center name',
            value: selectedCenter,
            items: centerOptions,
            itemLabel: (center) => center.centerName,
            onChanged: selectedArea == null ? null : onCenterChanged,
            validator: centerValidator,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: localCenterAddressController,
            readOnly: true,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Local center address',
            ),
            validator: (value) {
              if (selectedCenter == null) {
                return 'Select a local center first.';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}
