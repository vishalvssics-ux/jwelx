import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/login/login.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';

class LogoutScreen extends StatefulWidget {
  const LogoutScreen({super.key});

  @override
  State<LogoutScreen> createState() => _LogoutScreenState();
}

class _LogoutScreenState extends State<LogoutScreen> {
  String syncStatusMessage = "Checking vault sync status...";
  bool isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _loadSyncStatus();
  }

  Future<void> _loadSyncStatus() async {
    try {
      final data = await ApiService.instance.getProfile();
      final sync = data['vaultSync'] as Map<String, dynamic>?;
      if (mounted && sync != null) {
        setState(() {
          syncStatusMessage = (sync['statusMessage'] as String?) ??
              "All pieces synced — no unsaved appraisals";
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          syncStatusMessage = "Vault session ready for logout";
        });
      }
    }
  }

  Future<void> _performLogout() async {
    setState(() => isLoggingOut = true);
    try {
      await ApiService.instance.logout();
    } catch (_) {
      // Session is cleared even if backend is unreachable.
    }

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionManager.instance;

    return Scaffold(
      backgroundColor: const Color(0xFF191A20),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191A20),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Logout",
          style: TextStyle(fontSize: 15),
        ),
      ),
      body: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(15, 5, 15, 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF9F8FD),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              // Logo and App Name
              Row(
                children: [
                  Container(
                    height: 27,
                    width: 27,
                    decoration: BoxDecoration(
                      color: const Color(0xFF003FAD),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Icon(
                      Icons.diamond,
                      color: Colors.white,
                      size: 18,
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
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      session.vaultCode,
                      style: const TextStyle(fontSize: 9),
                    ),
                  ),
                ],
              ),

              // Logout Confirmation Card
              Expanded(
                child: Center(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 34,
                          width: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCE3E3),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Icon(
                            Icons.logout,
                            color: Color(0xFFB91C1C),
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          "Log out of Vault?",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF171B2B),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          "You will need to sign in again with your "
                          "work email or biometrics to access "
                          "${session.businessName}.",
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.black54,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F0FC),
                            border: Border.all(
                              color: const Color(0xFFE0DCEC),
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.cloud_done_outlined,
                                size: 14,
                                color: Color(0xFF003FAD),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  syncStatusMessage,
                                  style: const TextStyle(
                                    fontSize: 9,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 34,
                          child: ElevatedButton(
                            onPressed: isLoggingOut
                                ? null
                                : () {
                                    showDialog(
                                      context: context,
                                      builder: (dialogContext) {
                                        return AlertDialog(
                                          title: const Text("Confirm Logout"),
                                          content: const Text(
                                            "Are you sure you want to "
                                            "log out of CaratLens?",
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () {
                                                Navigator.pop(dialogContext);
                                              },
                                              child: const Text("Cancel"),
                                            ),
                                            TextButton(
                                              onPressed: () {
                                                Navigator.pop(dialogContext);
                                                _performLogout();
                                              },
                                              child: const Text(
                                                "Log out",
                                                style: TextStyle(
                                                  color: Colors.red,
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    );
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFBE1717),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            child: isLoggingOut
                                ? const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    "Log out",
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          height: 34,
                          child: OutlinedButton(
                            onPressed: isLoggingOut
                                ? null
                                : () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.black87,
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            child: const Text(
                              "Stay signed in",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Color(0xFFE0DFE5)),
                  ),
                ),
                child: Center(
                  child: Text(
                    "SESSION  ·  ${session.email.toUpperCase()}",
                    style: const TextStyle(
                      fontSize: 8,
                      color: Colors.black54,
                      letterSpacing: 0.5,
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
}
