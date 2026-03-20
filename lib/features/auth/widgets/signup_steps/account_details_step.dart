import 'package:flutter/material.dart';

import 'step_section.dart';

class AccountDetailsStep extends StatelessWidget {
  const AccountDetailsStep({
    super.key,
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    required this.requiredValidator,
    required this.onToggleObscurePassword,
  });

  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final String? Function(String?) requiredValidator;
  final VoidCallback onToggleObscurePassword;

  @override
  Widget build(BuildContext context) {
    return StepSection(
      sectionKey: const ValueKey('account-step'),
      child: Column(
        children: [
          TextFormField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'member@uecfi.org',
            ),
            validator: (value) {
              final requiredResult = requiredValidator(value);
              if (requiredResult != null) {
                return requiredResult;
              }
              if (!value!.contains('@')) {
                return 'Enter a valid email.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: passwordController,
            obscureText: obscurePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              suffixIcon: IconButton(
                onPressed: onToggleObscurePassword,
                icon: Icon(
                  obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) {
              final requiredResult = requiredValidator(value);
              if (requiredResult != null) {
                return requiredResult;
              }
              if (value!.length < 6) {
                return 'Password must be at least 6 characters.';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}
