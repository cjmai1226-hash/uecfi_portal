import 'package:flutter/material.dart';

class StepSection extends StatelessWidget {
  const StepSection({super.key, required this.sectionKey, required this.child});

  final Key sectionKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(key: sectionKey, child: child);
  }
}
