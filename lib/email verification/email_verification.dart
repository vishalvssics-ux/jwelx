import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_jewelix_/login/login.dart';
import 'package:flutter_jewelix_/navigation/main_navigation_screen.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';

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
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    email = (widget.email != null && widget.email!.isNotEmpty)
        ? widget.email!
        : (SessionManager.instance.email.isNotEmpty
            ? SessionManager.instance.email
            : "elena@vance-estate.co.uk");
    devOtpHint = widget.devOtpHint;
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFB91C1C) : null,
      ),
    );
  }

  Future<void> _handleVerify() async {
    final otp = otpControllers.map((e) => e.text).join();
    if (otp.length != 6) {
      _showSnackBar("Please enter the 6-digit code", isError: true);
      return;
    }

    setState(() => isLoading = true);
    try {
      if (widget.isPasswordReset) {
        await ApiService.instance.verifyResetOtp(email: email, otp: otp);
        if (!mounted) return;
        setState(() => isLoading = false);
        await _showSetNewPasswordDialog(otp);
        return;
      }

      await ApiService.instance.verifyEmail(email: email, otp: otp);
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
        (route) => false,
      );
    } on ApiException catch (e) {
      _showSnackBar(e.message, isError: true);
    } catch (e) {
      _showSnackBar("Verification failed: $e", isError: true);
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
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
              title: const Text("Set New Password"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: "New password (8+ chars & 1 number)",
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: confirmController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: "Confirm new password",
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final newPassword = passwordController.text;
                          if (newPassword.length < 8 ||
                              !RegExp(r'\d').hasMatch(newPassword)) {
                            _showSnackBar(
                              "Password must be 8+ characters with one number",
                              isError: true,
                            );
                            return;
                          }
                          if (newPassword != confirmController.text) {
                            _showSnackBar(
                              "Passwords do not match",
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() => saving = true);
                          try {
                            await ApiService.instance.resetPassword(
                              email: email,
                              otp: otp,
                              newPassword: newPassword,
                            );
                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext);
                            _showSnackBar(
                              "Password reset successfully. Please sign in.",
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
                          height: 14,
                          width: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text("Reset Password"),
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
    setState(() => isLoading = true);
    try {
      final response = widget.isPasswordReset
          ? await ApiService.instance.forgotPassword(email: email)
          : await ApiService.instance.resendOtp(email: email);

      setState(() {
        devOtpHint = response['devOtp']?.toString();
      });

      _showSnackBar(
        (response['message'] as String?) ?? "Verification code sent",
      );
    } on ApiException catch (e) {
      _showSnackBar(e.message, isError: true);
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _handleChangeEmailDialog() async {
    final controller = TextEditingController(text: email);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Change Email"),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              hintText: "Enter new email",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                final newEmail = controller.text.trim();
                if (!newEmail.contains("@")) {
                  _showSnackBar("Please enter a valid email", isError: true);
                  return;
                }
                Navigator.pop(dialogContext);
                if (widget.isPasswordReset) {
                  setState(() => email = newEmail);
                  await _handleResendCode();
                  return;
                }

                setState(() => isLoading = true);
                try {
                  final response = await ApiService.instance.changeEmail(
                    currentEmail: email,
                    newEmail: newEmail,
                  );
                  setState(() {
                    email = newEmail;
                    devOtpHint = response['devOtp']?.toString();
                  });
                  _showSnackBar(
                    (response['message'] as String?) ??
                        "Email updated and new code sent",
                  );
                } on ApiException catch (e) {
                  _showSnackBar(e.message, isError: true);
                } finally {
                  if (mounted) setState(() => isLoading = false);
                }
              },
              child: const Text("Update"),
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
          title: const Text("Contact Support"),
          content: TextField(
            controller: messageController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: "Describe your issue receiving the code...",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                final msg = messageController.text.trim();
                if (msg.isEmpty) return;
                Navigator.pop(dialogContext);
                try {
                  final res = await ApiService.instance.createSupportTicket(
                    email: email,
                    subject: widget.isPasswordReset
                        ? 'Password Recovery Support'
                        : 'Email Verification Support',
                    message: msg,
                  );
                  _showSnackBar(
                    (res['message'] as String?) ?? "Support request submitted",
                  );
                } on ApiException catch (e) {
                  _showSnackBar(e.message, isError: true);
                }
              },
              child: const Text("Send"),
            ),
          ],
        );
      },
    );
    messageController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF191A20),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191A20),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.isPasswordReset ? "Verify Recovery Code" : "Email Verification",
          style: const TextStyle(fontSize: 15),
        ),
      ),
      body: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 5, 14, 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF9F8FD),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),

                      // Logo and App Name
                      Row(
                        children: [
                          Container(
                            height: 26,
                            width: 26,
                            decoration: BoxDecoration(
                              color: const Color(0xFF003FAD),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const Icon(
                              Icons.diamond,
                              color: Colors.white,
                              size: 17,
                            ),
                          ),
                          const SizedBox(width: 7),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "CaratLens",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                "ASSAY VAULT",
                                style: TextStyle(
                                  fontSize: 8,
                                  color: Colors.grey,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.grey.shade300,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              "v4.2",
                              style: TextStyle(fontSize: 9),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Row(
                          children: [
                            Icon(Icons.arrow_back, size: 12),
                            SizedBox(width: 4),
                            Text(
                              "Back to sign in",
                              style: TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      Text(
                        widget.isPasswordReset
                            ? "Enter Recovery Code"
                            : "Verify Your Email",
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF171B2B),
                        ),
                      ),

                      const SizedBox(height: 5),

                      const Text(
                        "Enter the 6-digit code sent to",
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),

                      Text(
                        email,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),

                      if (devOtpHint != null && devOtpHint!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          "Dev code: $devOtpHint",
                          style: const TextStyle(
                            fontSize: 9,
                            color: Color(0xFF003FAD),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],

                      const SizedBox(height: 12),

                      // OTP Form
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: Colors.grey.shade300,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Verification code",
                              style: TextStyle(fontSize: 10),
                            ),
                            const SizedBox(height: 8),

                            Row(
                              children: List.generate(6, (index) {
                                return Expanded(
                                  child: Container(
                                    height: 35,
                                    margin: const EdgeInsets.only(right: 4),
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
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      decoration: InputDecoration(
                                        counterText: "",
                                        contentPadding: EdgeInsets.zero,
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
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

                            const SizedBox(height: 9),

                            SizedBox(
                              width: double.infinity,
                              height: 34,
                              child: ElevatedButton(
                                onPressed: isLoading ? null : _handleVerify,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF003FAD),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                child: isLoading
                                    ? const SizedBox(
                                        height: 16,
                                        width: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        widget.isPasswordReset
                                            ? "Verify & Reset Password"
                                            : "Verify Email Address",
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),

                            const SizedBox(height: 9),

                            Row(
                              children: [
                                GestureDetector(
                                  onTap: isLoading ? null : _handleResendCode,
                                  child: const Text(
                                    "Resend code",
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: Color(0xFF003FAD),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                GestureDetector(
                                  onTap: isLoading
                                      ? null
                                      : _handleChangeEmailDialog,
                                  child: const Text(
                                    "Change email",
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F0FC),
                          border: Border.all(
                            color: const Color(0xFFE0DCEC),
                          ),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.mark_email_read_outlined,
                              size: 14,
                              color: Color(0xFFB58A40),
                            ),
                            SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                "Verified accounts unlock AI\n"
                                "hallmark exports and vault sync.",
                                style: TextStyle(
                                  fontSize: 9,
                                  color: Colors.black54,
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
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: Color(0xFFE0DFE5),
                    ),
                  ),
                ),
                child: Center(
                  child: GestureDetector(
                    onTap: _handleContactSupport,
                    child: RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                        children: [
                          TextSpan(text: "Did not receive the email? "),
                          TextSpan(
                            text: "Contact support",
                            style: TextStyle(
                              color: Color(0xFF003FAD),
                              fontWeight: FontWeight.bold,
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
