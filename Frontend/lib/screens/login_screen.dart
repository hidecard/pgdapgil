part of '../app.dart';

class _LoginScreen extends StatelessWidget {
  const _LoginScreen({
    required this.nameController,
    required this.passwordController,
    required this.onSignIn,
    this.isLoading = false,
  });

  final TextEditingController nameController;
  final TextEditingController passwordController;
  final VoidCallback onSignIn;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _BrandMark(),
                  const SizedBox(height: 40),
                  Text(
                    'Welcome back',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sign in to manage your student fund.',
                    style: TextStyle(color: _muted),
                  ),
                  const SizedBox(height: 28),
                  const SizedBox(height: 24),
                  _LabeledField(
                    label: 'Username / student roll number',
                    controller: nameController,
                    hint: 'admin or STU-001',
                    prefixIcon: Icons.person_outline_rounded,
                    fieldKey: const Key('login-username-field'),
                  ),
                  const SizedBox(height: 18),
                  _LabeledField(
                    label: 'Password',
                    controller: passwordController,
                    hint: 'Enter your password',
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: true,
                    fieldKey: const Key('login-password-field'),
                  ),
                  const SizedBox(height: 26),
                  _PrimaryButton(
                    label: isLoading ? 'Signing in...' : 'Sign in',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: isLoading ? () {} : onSignIn,
                  ),
                  const SizedBox(height: 18),
                  const SizedBox(height: 30),
                  const _LoginSummaryCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
