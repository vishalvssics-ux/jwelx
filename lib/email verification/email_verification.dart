import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_jewelix_/login/login.dart';
import 'package:flutter_jewelix_/navigation/main_navigation_screen.dart';
import 'package:flutter_jewelix_/providers/auth_provider.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:provider/provider.dart';

class EmailVerificationScreen extends StatefulWidget {
  final String? email;
  final bool isPasswordReset;
  final String? devOtpHint;

  const EmailVerificationScreen({
    super.key,
    this.email,
    this.isPasswordReset = false,
    this.devOtpHint,
  });

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final List<TextEditingController> otpControllers =
      List.generate(6, (index) => TextEditingController());
  final List<FocusNode> focusNodes = List.generate(6, (index) => FocusNode());

  late String email;
  String? devOtpHint;

  @override
  void initState() {
    super.initState();
    final authEmail = context.read<AuthProvider>().email;
    email = (widget.email != null && widget.email!.isNotEmpty)
        ? widget.email!
        : authEmail;
    devOtpHint = widget.devOtpHint;
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.danger : AppTheme.primary,
      ),
    );
  }

  Future<void> _handleVerify() async {
    final otp = otpControllers.map((e) => e.text).join();
    if (otp.length != 6) {
      _showSnackBar('Please enter the 6-digit code', isError: true);
      return;
    }

    final auth = context.read<AuthProvider>();
    try {
      if (widget.isPasswordReset) {
        await auth.verifyResetOtp(email: email, otp: otp);
        if (!mounted) return;
        await _showSetNewPasswordDialog(otp);
        return;
      }

      await auth.verifyEmail(email: email, otp: otp);
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
        (route) => false,
      );
    } on ApiException catch (e) {
      _showSnackBar(e.message, isError: true);
    } catch (e) {
      _showSnackBar('Verification failed: $e', isError: true);
    }
  }

  Future<void> _showSetNewPasswordDialog(String otp) async {
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool saving = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Set New Password'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New password (8+ chars & 1 number)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: confirmController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirm new password',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final newPassword = passwordController.text;
                          if (newPassword.length < 8 ||
                              !RegExp(r'\d').hasMatch(newPassword)) {
                            _showSnackBar(
                              'Password must be 8+ characters with one number',
                              isError: true,
                            );
                            return;
                          }
                          if (newPassword != confirmController.text) {
                            _showSnackBar(
                              'Passwords do not match',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() => saving = true);
                          try {
                            await this.context.read<AuthProvider>().resetPassword(
                                  email: email,
                                  otp: otp,
                                  newPassword: newPassword,
                                );
                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext);
                            _showSnackBar(
                              'Password reset successfully. Please sign in.',
                            );
                            if (!mounted) return;
                            Navigator.pushAndRemoveUntil(
                              this.context,
                              MaterialPageRoute(
                                builder: (_) => const LoginScreen(),
                              ),
                              (route) => false,
                            );
                          } on ApiException catch (e) {
                            setDialogState(() => saving = false);
                            _showSnackBar(e.message, isError: true);
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Reset Password'),
                ),
              ],
            );
          },
        );
      },
    );

    passwordController.dispose();
    confirmController.dispose();
  }

  Future<void> _handleResendCode() async {
    final auth = context.read<AuthProvider>();
    try {
      final response = widget.isPasswordReset
          ? await auth.forgotPassword(email: email)
          : await auth.resendOtp(email: email);

      if (!mounted) return;
      setState(() => devOtpHint = response['devOtp']?.toString());
      _showSnackBar(
        (response['message'] as String?) ?? 'Verification code sent',
      );
    } on ApiException catch (e) {
      _showSnackBar(e.message, isError: true);
    }
  }

  Future<void> _handleChangeEmailDialog() async {
    final controller = TextEditingController(text: email);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Change Email'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(hintText: 'Enter new email'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newEmail = controller.text.trim();
                if (!newEmail.contains('@')) {
                  _showSnackBar('Please enter a valid email', isError: true);
                  return;
                }
                Navigator.pop(dialogContext);
                if (widget.isPasswordReset) {
                  setState(() => email = newEmail);
                  await _handleResendCode();
                  return;
                }

                try {
                  final response = await context.read<AuthProvider>().changeEmail(
                        currentEmail: email,
                        newEmail: newEmail,
                      );
                  if (!mounted) return;
                  setState(() {
                    email = newEmail;
                    devOtpHint = response['devOtp']?.toString();
                  });
                  _showSnackBar(
                    (response['message'] as String?) ??
                        'Email updated and new code sent',
                  );
                } on ApiException catch (e) {
                  _showSnackBar(e.message, isError: true);
                }
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
    controller.dispose();
  }

  Future<void> _handleContactSupport() async {
    final messageController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Contact Support'),
          content: TextField(
            controller: messageController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Describe your issue receiving the code...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final msg = messageController.text.trim();
                if (msg.isEmpty) return;
                Navigator.pop(dialogContext);
                try {
                  final res =
                      await context.read<AuthProvider>().createSupportTicket(
                            email: email,
                            subject: widget.isPasswordReset
                                ? 'Password Recovery Support'
                                : 'Email Verification Support',
                            message: msg,
                          );
                  _showSnackBar(
                    (res['message'] as String?) ?? 'Support request submitted',
                  );
                } on ApiException catch (e) {
                  _showSnackBar(e.message, isError: true);
                }
              },
              child: const Text('Send'),
            ),
          ],
        );
      },
    );
    messageController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(
          widget.isPasswordReset ? 'Verify Code' : 'Email Verification',
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 54,
                      width: 54,
                      decoration: BoxDecoration(
                        color: AppTheme.primarySoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.mark_email_read_outlined,
                        color: AppTheme.primary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      widget.isPasswordReset
                          ? 'Enter Recovery Code'
                          : 'Verify Your Email',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.muted,
                        ),
                        children: [
                          const TextSpan(text: 'Enter the 6-digit code sent to '),
                          TextSpan(
                            text: email,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (devOtpHint != null && devOtpHint!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Dev code: $devOtpHint',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration(radius: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Verification code',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: List.generate(6, (index) {
                              return Expanded(
                                child: Container(
                                  height: 52,
                                  margin: EdgeInsets.only(
                                    right: index < 5 ? 8 : 0,
                                  ),
                                  child: TextField(
                                    controller: otpControllers[index],
                                    focusNode: focusNodes[index],
                                    enabled: !isLoading,
                                    textAlign: TextAlign.center,
                                    keyboardType: TextInputType.number,
                                    maxLength: 1,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.ink,
                                    ),
                                    decoration: const InputDecoration(
                                      counterText: '',
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                    onChanged: (value) {
                                      if (value.isNotEmpty && index < 5) {
                                        focusNodes[index + 1].requestFocus();
                                      }
                                      if (value.isEmpty && index > 0) {
                                        focusNodes[index - 1].requestFocus();
                                      }
                                    },
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: isLoading ? null : _handleVerify,
                              child: isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      widget.isPasswordReset
                                          ? 'Verify & Reset Password'
                                          : 'Verify Email Address',
                                    ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              GestureDetector(
                                onTap: isLoading ? null : _handleResendCode,
                                child: const Text(
                                  'Resend code',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.primaryLight,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: isLoading
                                    ? null
                                    : _handleChangeEmailDialog,
                                child: const Text(
                                  'Change email',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.muted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.accentSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_outlined,
                            size: 19,
                            color: AppTheme.accent,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Verified accounts unlock AI hallmark exports and real-time vault sync.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.ink,
                              ),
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
                  onTap: _handleContactSupport,
                  child: const Text.rich(
                    TextSpan(
                      style: TextStyle(fontSize: 13, color: AppTheme.muted),
                      children: [
                        TextSpan(text: 'Did not receive the email? '),
                        TextSpan(
                          text: 'Contact support',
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

  @override
  void dispose() {
    for (final controller in otpControllers) {
      controller.dispose();
    }
    for (final node in focusNodes) {
      node.dispose();
    }
    super.dispose();
  }
}
