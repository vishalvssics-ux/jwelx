import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/logout/logout.dart';
import 'package:flutter_jewelix_/profile%20management/edit_profile_screen.dart';
import 'package:flutter_jewelix_/providers/profile_provider.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic> _profile = {};
  bool _biometricEnabled = true;

  @override
  void initState() {
    super.initState();
    final cached = context.read<ProfileProvider>().profile;
    if (cached != null) {
      _profile = Map<String, dynamic>.from(cached);
      _biometricEnabled = (_profile['biometricEnabled'] as bool?) ?? true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fetchProfile();
    });
  }

  Future<void> _fetchProfile() async {
    try {
      final profile = await context.read<ProfileProvider>().fetchProfile();
      if (mounted && profile != null) {
        setState(() {
          _profile = Map<String, dynamic>.from(profile);
          _biometricEnabled = (_profile['biometricEnabled'] as bool?) ?? true;
        });
      }
    } on ApiException catch (e) {
      _showSnackBar(e.message, isError: true);
    } catch (_) {}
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

  Future<void> _openEditProfile() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(initialProfile: _profile),
      ),
    );
    if (updated == true && mounted) {
      final latest = context.read<ProfileProvider>().profile;
      if (latest != null) {
        setState(() {
          _profile = Map<String, dynamic>.from(latest);
          _biometricEnabled = (_profile['biometricEnabled'] as bool?) ?? true;
        });
      }
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    final previous = _biometricEnabled;
    setState(() => _biometricEnabled = value);
    try {
      final data = await context
          .read<ProfileProvider>()
          .toggleBiometric(biometricEnabled: value);
      _showSnackBar(
        (data['message'] as String?) ??
            (value ? 'Biometric unlock enabled' : 'Biometric unlock disabled'),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _biometricEnabled = previous);
      _showSnackBar(e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<ProfileProvider>().isLoading;

    final fullName = (_profile['fullName'] as String?) ?? 'Dealer Account';
    final businessName = (_profile['businessName'] as String?) ?? '-';
    final email = (_profile['email'] as String?) ?? '-';
    final phone = (_profile['phone'] as String?) ?? '';
    final initials = (_profile['initials'] as String?) ?? 'CL';
    final vaultCode = (_profile['vaultCode'] as String?) ?? 'CL-0000';
    final isVerified = (_profile['isEmailVerified'] as bool?) ?? false;
    final passwordUpdatedLabel =
        (_profile['passwordUpdatedLabel'] as String?) ?? 'Updated recently';

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _openEditProfile,
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Edit'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primary,
                textStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: isLoading && _profile.isEmpty
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.primary),
              )
            : RefreshIndicator(
                onRefresh: _fetchProfile,
                color: AppTheme.primary,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  children: [
                    // Centered Luxury Profile Hero Card
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 26,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppTheme.heroGradient,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.22),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            height: 78,
                            width: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.accent.withValues(alpha: 0.2),
                              border: Border.all(
                                color: AppTheme.accent,
                                width: 2,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            fullName,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            businessName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: [
                              _heroPill(
                                Icons.qr_code_rounded,
                                vaultCode,
                                AppTheme.accent,
                              ),
                              _heroPill(
                                isVerified
                                    ? Icons.verified_rounded
                                    : Icons.pending_outlined,
                                isVerified ? 'Verified' : 'Unverified',
                                isVerified
                                    ? const Color(0xFF6EE7B7)
                                    : Colors.white70,
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 44,
                            child: ElevatedButton.icon(
                              onPressed: _openEditProfile,
                              icon: const Icon(Icons.edit_rounded, size: 17),
                              label: const Text('Edit Profile'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.accent,
                                foregroundColor: const Color(0xFF0A1D4A),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Read-only Dealer Details Card
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        'ACCOUNT DETAILS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.muted,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    Container(
                      decoration: AppTheme.cardDecoration(radius: 18),
                      child: Column(
                        children: [
                          _infoRow(
                            icon: Icons.person_outline_rounded,
                            label: 'Full Name',
                            value: fullName,
                          ),
                          const Divider(height: 1, indent: 64),
                          _infoRow(
                            icon: Icons.storefront_outlined,
                            label: 'Business / Vault',
                            value: businessName,
                          ),
                          const Divider(height: 1, indent: 64),
                          _infoRow(
                            icon: Icons.mail_outline_rounded,
                            label: 'Work Email',
                            value: email,
                          ),
                          const Divider(height: 1, indent: 64),
                          _infoRow(
                            icon: Icons.phone_outlined,
                            label: 'Phone Number',
                            value: phone.isNotEmpty ? phone : 'Not added',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Security Section
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        'SECURITY',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.muted,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    Container(
                      decoration: AppTheme.cardDecoration(radius: 18),
                      child: Column(
                        children: [
                          ListTile(
                            leading: Container(
                              height: 40,
                              width: 40,
                              decoration: BoxDecoration(
                                color: AppTheme.primarySoft,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.key_rounded,
                                size: 20,
                                color: AppTheme.primary,
                              ),
                            ),
                            title: const Text(
                              'Change password',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              passwordUpdatedLabel,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.muted,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: AppTheme.muted,
                            ),
                            onTap: () => _showChangePasswordDialog(context),
                          ),
                          const Divider(height: 1, indent: 68),
                          ListTile(
                            leading: Container(
                              height: 40,
                              width: 40,
                              decoration: BoxDecoration(
                                color: AppTheme.accentSoft,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.fingerprint_rounded,
                                size: 21,
                                color: AppTheme.accent,
                              ),
                            ),
                            title: const Text(
                              'Biometric unlock',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: const Text(
                              'Require Face ID or Touch ID',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.muted,
                              ),
                            ),
                            trailing: Switch(
                              value: _biometricEnabled,
                              activeThumbColor: AppTheme.primary,
                              onChanged: _toggleBiometric,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Logout Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LogoutScreen(),
                          ),
                        ),
                        icon: const Icon(
                          Icons.logout_rounded,
                          size: 19,
                          color: AppTheme.danger,
                        ),
                        label: const Text(
                          'Log out of Vault',
                          style: TextStyle(
                            color: AppTheme.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: AppTheme.danger.withValues(alpha: 0.4),
                          ),
                          backgroundColor:
                              AppTheme.dangerSoft.withValues(alpha: 0.35),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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

  Widget _heroPill(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        bool updating = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Change Password'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: currentPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: 'Current password',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: newPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: 'New password (8+ chars, 1 number)',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      updating ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: updating
                      ? null
                      : () async {
                          final newPassword = newPasswordController.text;
                          if (newPassword.length < 8 ||
                              !RegExp(r'\d').hasMatch(newPassword)) {
                            _showSnackBar(
                              'Password must be 8+ characters with one number',
                              isError: true,
                            );
                            return;
                          }
                          setDialogState(() => updating = true);
                          try {
                            final data = await this
                                .context
                                .read<ProfileProvider>()
                                .changePassword(
                                  currentPassword:
                                      currentPasswordController.text,
                                  newPassword: newPassword,
                                );
                            final profile =
                                data['profile'] as Map<String, dynamic>?;
                            if (mounted && profile != null) {
                              setState(() {
                                _profile = Map<String, dynamic>.from(profile);
                              });
                            }
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                            _showSnackBar(
                              (data['message'] as String?) ??
                                  'Password updated successfully',
                            );
                          } on ApiException catch (e) {
                            setDialogState(() => updating = false);
                            _showSnackBar(e.message, isError: true);
                          }
                        },
                  child: updating
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Update'),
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
}
