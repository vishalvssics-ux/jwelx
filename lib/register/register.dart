import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/email%20verification/email_verification.dart';
import 'package:flutter_jewelix_/providers/auth_provider.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:provider/provider.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final nameController = TextEditingController();
  final businessController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool obscurePassword = true;
  bool agreeTerms = false;

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.danger : AppTheme.primary,
      ),
    );
  }

  Future<void> _handleRegister() async {
    final fullName = nameController.text.trim();
    final businessName = businessController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (fullName.isEmpty ||
        businessName.isEmpty ||
        email.isEmpty ||
        password.isEmpty) {
      _showSnackBar('Please fill all fields', isError: true);
      return;
    }

    if (password.length < 8 || !RegExp(r'\d').hasMatch(password)) {
      _showSnackBar(
        'Password must have 8 characters and one number',
        isError: true,
      );
      return;
    }

    if (!agreeTerms) {
      _showSnackBar('Please accept Terms and Conditions', isError: true);
      return;
    }

    try {
      final response = await context.read<AuthProvider>().register(
            fullName: fullName,
            businessName: businessName,
            email: email,
            password: password,
            agreeTerms: agreeTerms,
          );

      if (!mounted) return;
      final devOtp = response['devOtp']?.toString();

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EmailVerificationScreen(
            email: email,
            isPasswordReset: false,
            devOtpHint: devOtp,
          ),
        ),
      );
    } on ApiException catch (e) {
      _showSnackBar(e.message, isError: true);
    } catch (e) {
      _showSnackBar('Registration failed: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Create Vault Account',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Set up your dealer profile to scan hallmarks and catalog pieces.',
                      style: TextStyle(fontSize: 13, color: AppTheme.muted),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration(radius: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Full name'),
                          TextField(
                            controller: nameController,
                            enabled: !isLoading,
                            decoration: const InputDecoration(
                              hintText: 'Enter your full name',
                              prefixIcon: Icon(Icons.person_outline, size: 19),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _label('Business or vault name'),
                          TextField(
                            controller: businessController,
                            enabled: !isLoading,
                            decoration: const InputDecoration(
                              hintText: 'Enter business or vault name',
                              prefixIcon: Icon(Icons.store_outlined, size: 19),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _label('Work email'),
                          TextField(
                            controller: emailController,
                            enabled: !isLoading,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              hintText: 'Enter your work email',
                              prefixIcon: Icon(Icons.mail_outline, size: 19),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _label('Password'),
                          TextField(
                            controller: passwordController,
                            enabled: !isLoading,
                            obscureText: obscurePassword,
                            decoration: InputDecoration(
                              hintText: 'Create a password',
                              prefixIcon:
                                  const Icon(Icons.lock_outline, size: 19),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 19,
                                ),
                                onPressed: () => setState(
                                  () => obscurePassword = !obscurePassword,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'At least 8 characters with one number',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.muted,
                            ),
                          ),
                          const SizedBox(height: 14),
                          InkWell(
                            onTap: isLoading
                                ? null
                                : () => setState(
                                      () => agreeTerms = !agreeTerms,
                                    ),
                            borderRadius: BorderRadius.circular(8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  height: 22,
                                  width: 24,
                                  child: Checkbox(
                                    value: agreeTerms,
                                    activeColor: AppTheme.primary,
                                    onChanged: isLoading
                                        ? null
                                        : (value) => setState(
                                              () => agreeTerms = value ?? false,
                                            ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'I agree to the CaratLens Terms of Service and Vault Privacy Policy.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 50,
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: isLoading ? null : _handleRegister,
                              child: isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Create Vault Account'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: const BoxDecoration(
                color: AppTheme.surface,
                border: Border(top: BorderSide(color: AppTheme.border)),
              ),
              child: Center(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Text.rich(
                    TextSpan(
                      style: TextStyle(fontSize: 13, color: AppTheme.muted),
                      children: [
                        TextSpan(text: 'Already have an account? '),
                        TextSpan(
                          text: 'Sign in',
                          style: TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppTheme.ink,
        ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    businessController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}
