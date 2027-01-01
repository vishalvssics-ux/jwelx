import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/providers/profile_provider.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:provider/provider.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic>? initialProfile;

  const EditProfileScreen({
    super.key,
    this.initialProfile,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final businessController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

  String initials = 'CL';
  String vaultCode = 'CL-0000';

  @override
  void initState() {
    super.initState();
    final profile =
        widget.initialProfile ?? context.read<ProfileProvider>().profile;
    if (profile != null) {
      nameController.text = (profile['fullName'] as String?) ?? '';
      businessController.text = (profile['businessName'] as String?) ?? '';
      emailController.text = (profile['email'] as String?) ?? '';
      phoneController.text = (profile['phone'] as String?) ?? '';
      initials = (profile['initials'] as String?) ?? 'CL';
      vaultCode = (profile['vaultCode'] as String?) ?? 'CL-0000';
    }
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

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final data = await context.read<ProfileProvider>().updateProfile(
            fullName: nameController.text.trim(),
            businessName: businessController.text.trim(),
            email: emailController.text.trim(),
            phone: phoneController.text.trim(),
          );
      if (!mounted) return;
      _showSnackBar((data['message'] as String?) ?? 'Profile updated');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      _showSnackBar(e.message, isError: true);
    } catch (e) {
      _showSnackBar('Failed to save profile: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.watch<ProfileProvider>().isSaving;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: [
                    // Avatar preview header
                    Center(
                      child: Column(
                        children: [
                          Container(
                            height: 82,
                            width: 82,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: AppTheme.heroGradient,
                              border: Border.all(
                                color: AppTheme.accent,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppTheme.primary.withValues(alpha: 0.2),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.accentSoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              'Vault ID · $vaultCode',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration(radius: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Personal & Business Info',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _label('Full name'),
                          TextFormField(
                            controller: nameController,
                            enabled: !isSaving,
                            decoration: const InputDecoration(
                              hintText: 'Enter full name',
                              prefixIcon: Icon(Icons.person_outline, size: 19),
                            ),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Full name is required'
                                    : null,
                          ),
                          const SizedBox(height: 14),
                          _label('Business or vault name'),
                          TextFormField(
                            controller: businessController,
                            enabled: !isSaving,
                            decoration: const InputDecoration(
                              hintText: 'Enter business name',
                              prefixIcon: Icon(Icons.store_outlined, size: 19),
                            ),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Business name is required'
                                    : null,
                          ),
                          const SizedBox(height: 14),
                          _label('Work email'),
                          TextFormField(
                            controller: emailController,
                            enabled: !isSaving,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              hintText: 'Enter work email',
                              prefixIcon: Icon(Icons.mail_outline, size: 19),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Email is required';
                              }
                              if (!v.contains('@')) {
                                return 'Enter a valid email';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _label('Phone number'),
                          TextFormField(
                            controller: phoneController,
                            enabled: !isSaving,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              hintText: 'Enter phone number',
                              prefixIcon: Icon(Icons.phone_outlined, size: 19),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Sticky Bottom Save Bar
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: const BoxDecoration(
                  color: AppTheme.surface,
                  border: Border(top: BorderSide(color: AppTheme.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed:
                              isSaving ? null : () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: isSaving ? null : _saveChanges,
                          icon: isSaving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.check_rounded, size: 19),
                          label: Text(isSaving ? 'Saving...' : 'Save Changes'),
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
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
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
    phoneController.dispose();
    super.dispose();
  }
}
