import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/logout/logout.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final nameController = TextEditingController();
  final businessController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

  bool biometricEnabled = true;
  bool isVerified = false;
  String vaultCode = "CL-0000";
  String initials = "CL";
  String passwordUpdatedLabel = "Last updated recently";

  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    _hydrateFromCache();
    _fetchProfile();
  }

  void _hydrateFromCache() {
    final user = SessionManager.instance.user;
    if (user != null) {
      _applyProfileMap(user);
    }
  }

  void _applyProfileMap(Map<String, dynamic> profile) {
    nameController.text = (profile['fullName'] as String?) ?? '';
    businessController.text = (profile['businessName'] as String?) ?? '';
    emailController.text = (profile['email'] as String?) ?? '';
    phoneController.text = (profile['phone'] as String?) ?? '';
    biometricEnabled = (profile['biometricEnabled'] as bool?) ?? true;
    isVerified = (profile['isEmailVerified'] as bool?) ?? false;
    vaultCode = (profile['vaultCode'] as String?) ?? 'CL-0000';
    initials = (profile['initials'] as String?) ?? 'CL';
    passwordUpdatedLabel =
        (profile['passwordUpdatedLabel'] as String?) ?? 'Updated recently';
  }

  Future<void> _fetchProfile() async {
    try {
      final data = await ApiService.instance.getProfile();
      final profile = data['profile'] as Map<String, dynamic>?;
      if (mounted && profile != null) {
        setState(() {
          _applyProfileMap(profile);
          isLoading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        _showSnackBar(e.message, isError: true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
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

  Future<void> _saveProfile() async {
    setState(() => isSaving = true);
    try {
      final data = await ApiService.instance.updateProfile(
        fullName: nameController.text.trim(),
        businessName: businessController.text.trim(),
        email: emailController.text.trim(),
        phone: phoneController.text.trim(),
      );
      final profile = data['profile'] as Map<String, dynamic>?;
      if (mounted && profile != null) {
        setState(() => _applyProfileMap(profile));
      }
      _showSnackBar((data['message'] as String?) ?? "Profile changes saved");
    } on ApiException catch (e) {
      _showSnackBar(e.message, isError: true);
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    final previous = biometricEnabled;
    setState(() => biometricEnabled = value);
    try {
      final data =
          await ApiService.instance.toggleBiometric(biometricEnabled: value);
      _showSnackBar(
        (data['message'] as String?) ??
            (value ? "Biometric unlock enabled" : "Biometric unlock disabled"),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => biometricEnabled = previous);
      _showSnackBar(e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF191A20),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191A20),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "User Profile Management",
          style: TextStyle(fontSize: 15),
        ),
      ),
      body: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 5, 16, 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF9F8FD),
            borderRadius: BorderRadius.circular(10),
          ),
          child: isLoading && nameController.text.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF003FAD)),
                )
              : Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            // Profile Header
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () => Navigator.pop(context),
                                  icon: const Icon(Icons.arrow_back, size: 18),
                                ),
                                const Expanded(
                                  child: Text(
                                    "Profile & Account",
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    border:
                                        Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    vaultCode,
                                    style: const TextStyle(fontSize: 9),
                                  ),
                                ),
                              ],
                            ),

                            const Divider(),
                            const SizedBox(height: 8),

                            // User Information Card
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    height: 34,
                                    width: 34,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF003FAD),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        initials,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nameController.text.isNotEmpty
                                              ? nameController.text
                                              : "Dealer Account",
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          businessController.text,
                                          style: const TextStyle(
                                            fontSize: 9,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF5F5F5),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          isVerified
                                              ? Icons.verified_outlined
                                              : Icons.pending_outlined,
                                          size: 10,
                                          color: isVerified
                                              ? Colors.brown
                                              : Colors.grey,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          isVerified ? "Verified" : "Unverified",
                                          style: const TextStyle(fontSize: 9),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 11),

                            // Dealer Details Card
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Dealer details",
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  buildLabel("Full name"),
                                  buildTextField(
                                    nameController,
                                    Icons.person_outline,
                                  ),
                                  const SizedBox(height: 9),
                                  buildLabel("Business or vault name"),
                                  buildTextField(
                                    businessController,
                                    Icons.store_outlined,
                                  ),
                                  const SizedBox(height: 9),
                                  buildLabel("Work email"),
                                  buildTextField(
                                    emailController,
                                    Icons.mail_outline,
                                    keyboardType: TextInputType.emailAddress,
                                  ),
                                  const SizedBox(height: 9),
                                  buildLabel("Phone"),
                                  buildTextField(
                                    phoneController,
                                    Icons.phone_outlined,
                                    keyboardType: TextInputType.phone,
                                  ),
                                  const SizedBox(height: 9),
                                  SizedBox(
                                    height: 34,
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: isSaving ? null : _saveProfile,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF003FAD),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                      ),
                                      child: isSaving
                                          ? const SizedBox(
                                              height: 16,
                                              width: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Text(
                                              "Save Profile Changes",
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 10),

                            // Change Password
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: ListTile(
                                dense: true,
                                leading: const Icon(
                                  Icons.key_outlined,
                                  size: 15,
                                ),
                                title: const Text(
                                  "Change password",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  passwordUpdatedLabel,
                                  style: const TextStyle(fontSize: 9),
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right,
                                  size: 17,
                                ),
                                onTap: () => showChangePasswordDialog(context),
                              ),
                            ),

                            const SizedBox(height: 6),

                            // Biometric Unlock
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: ListTile(
                                dense: true,
                                leading: const Icon(
                                  Icons.fingerprint,
                                  size: 16,
                                ),
                                title: const Text(
                                  "Biometric unlock",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: const Text(
                                  "Require Face ID or Touch ID",
                                  style: TextStyle(fontSize: 9),
                                ),
                                trailing: Checkbox(
                                  value: biometricEnabled,
                                  activeColor: const Color(0xFF003FAD),
                                  onChanged: (value) {
                                    if (value != null) {
                                      _toggleBiometric(value);
                                    }
                                  },
                                ),
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Logout Button
                            SizedBox(
                              width: double.infinity,
                              height: 36,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const LogoutScreen(),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.logout,
                                  size: 14,
                                  color: Colors.red,
                                ),
                                label: const Text(
                                  "Log out of Vault",
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                    color: Color(0xFFD66B73),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 10),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(label, style: const TextStyle(fontSize: 9)),
    );
  }

  Widget buildTextField(
    TextEditingController controller,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return SizedBox(
      height: 35,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(fontSize: 10),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, size: 14),
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }

  void showChangePasswordDialog(BuildContext context) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        bool updating = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Change Password"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: currentPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: "Current password",
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: newPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: "New password (8+ chars, 1 number)",
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: updating
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: updating
                      ? null
                      : () async {
                          final newPassword = newPasswordController.text;
                          if (newPassword.length < 8 ||
                              !RegExp(r'\d').hasMatch(newPassword)) {
                            _showSnackBar(
                              "Password must be 8+ characters with one number",
                              isError: true,
                            );
                            return;
                          }
                          setDialogState(() => updating = true);
                          try {
                            final data = await ApiService.instance.changePassword(
                              currentPassword: currentPasswordController.text,
                              newPassword: newPassword,
                            );
                            final profile =
                                data['profile'] as Map<String, dynamic>?;
                            if (mounted && profile != null) {
                              setState(() => _applyProfileMap(profile));
                            }
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                            _showSnackBar(
                              (data['message'] as String?) ??
                                  "Password updated successfully",
                            );
                          } on ApiException catch (e) {
                            setDialogState(() => updating = false);
                            _showSnackBar(e.message, isError: true);
                          }
                        },
                  child: updating
                      ? const SizedBox(
                          height: 14,
                          width: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text("Update"),
                ),
              ],
            );
          },
        );
      },
    ).then((_) {
      currentPasswordController.dispose();
      newPasswordController.dispose();
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    businessController.dispose();
    emailController.dispose();
    phoneController.dispose();
    super.dispose();
  }
}
