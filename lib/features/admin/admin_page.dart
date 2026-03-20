import 'package:flutter/material.dart';

import '../../shared/widgets/section_panel.dart';
import 'role_assignments_page.dart';
import 'signup_approvals_page.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Administrator Tools')),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF9FAFB), Color(0xFFF2F4F7)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Admin Overview', style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    'Open the specific admin workflow you need instead of loading both tools in one page.',
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      _AdminCard(
                        title: 'Pending signups',
                        value: '18',
                        detail: 'Users waiting for portal approval',
                        actionLabel: 'Open approvals',
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const SignupApprovalsPage(),
                            ),
                          );
                        },
                      ),
                      _AdminCard(
                        title: 'Role assignments',
                        value: '9',
                        detail: 'Members needing role changes',
                        actionLabel: 'Open roles',
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const RoleAssignmentsPage(),
                            ),
                          );
                        },
                      ),
                      const _AdminCard(
                        title: 'Access reviews',
                        value: '5',
                        detail: 'Portal permissions under review',
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const SectionPanel(child: _AdminActions()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminActions extends StatelessWidget {
  const _AdminActions();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Available Workflows', style: theme.textTheme.titleLarge),
        const SizedBox(height: 16),
        Text(
          'Use Signup Approvals to activate pending users and Role Assignments to move members into the correct portal roles.',
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({
    required this.title,
    required this.value,
    required this.detail,
    this.actionLabel,
    this.onPressed,
  });

  final String title;
  final String value;
  final String detail;
  final String? actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 300,
      child: SectionPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 10),
            Text(value, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(detail, style: theme.textTheme.bodyMedium),
            if (actionLabel != null && onPressed != null) ...[
              const SizedBox(height: 16),
              TextButton(onPressed: onPressed, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
