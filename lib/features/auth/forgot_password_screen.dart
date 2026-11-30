import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/primary_button.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot password')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Text('Get help signing in', style: AppTextStyles.h2()),
                const SizedBox(height: 12),
                const Text(
                  'Email recovery is unavailable. Contact the venue owner '
                  'for help with your account.',
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Back to sign in',
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.goNamed('login');
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
