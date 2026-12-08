import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/address_autocomplete_field.dart';
import '../../core/widgets/civic_ui.dart';
import '../../core/widgets/primary_button.dart';
import '../../features/auth/auth_controller.dart';
import '../../models/user.dart';
import '../../services/portal_api.dart';

/// User Profile & Settings Hub (`Screen 13`).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _mobile = TextEditingController();
  final _address = TextEditingController();
  String _gender = 'Other';
  String? _profileImage;
  bool _saving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _hydrate(context.read<AuthController>().currentUser);
  }

  void _hydrate(User? user) {
    if (user == null) return;
    _firstName.text = user.firstName;
    _lastName.text = user.lastName;
    _gender = ['Female', 'Male', 'Other'].contains(user.gender) ? user.gender : 'Other';
    _mobile.text = user.mobile;
    _address.text = user.address;
    _profileImage = user.profileImage;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _mobile.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 80,
      );
      if (file == null) return;
      final dataUrl = await ImageDataHelper.xFileToDataUrl(file);
      if (mounted) setState(() => _profileImage = dataUrl);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      final api = context.read<PortalApi>();
      final auth = context.read<AuthController>();
      final updated = await api.updateMe({
        'firstName': _firstName.text.trim(),
        'lastName': _lastName.text.trim(),
        'gender': _gender,
        'mobile': _mobile.text.trim(),
        'address': _address.text.trim(),
        if (_profileImage != null) 'profileImage': _profileImage,
      });
      await auth.setCurrentUser(updated);
      if (!mounted) return;
      _hydrate(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sendPasswordReset() async {
    final auth = context.read<AuthController>();
    final email = auth.currentUser?.email ?? '';
    if (email.isEmpty) return;
    try {
      final msg = await auth.requestPasswordReset(email: email);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _deleteAccount() async {
    final auth = context.read<AuthController>();
    final user = auth.currentUser;
    if (user == null) return;
    final idController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account Permanently?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Confirm by typing your Account ID: ${user.id}'),
            const SizedBox(height: 12),
            TextField(
              controller: idController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Account ID'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || idController.text.trim() != '${user.id}' || !mounted) return;
    try {
      await context.read<PortalApi>().deleteMyAccount();
      await auth.logout();
      if (mounted) context.go('/login');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final auth = context.watch<AuthController>();
    final user = auth.currentUser;
    if (user == null) return const SizedBox.shrink();

    final needsDetails = auth.needsContactDetails(user);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        SurfaceCard(
          color: user.role == 'admin' ? p.adminHeroStart : p.heroStart,
          child: Row(
            children: [
              GestureDetector(
                onTap: _pickAvatar,
                child: Stack(
                  children: [
                    if (_profileImage != null && _profileImage!.isNotEmpty)
                      ClipOval(
                        child: SmartMediaImage(source: _profileImage!, height: 64, width: 64, borderRadius: 32),
                      )
                    else
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: p.primary,
                        child: Text(user.initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                      ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: p.card, shape: BoxShape.circle, border: Border.all(color: p.border)),
                        child: Icon(Icons.camera_alt_outlined, size: 13, color: p.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.fullName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(user.email, style: TextStyle(fontSize: 13, color: p.mutedFg)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        StatusBadge(status: user.role),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(999)),
                          child: Text('ID #${user.id}', style: AppTheme.monoStyle(context, size: 11)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (needsDetails) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.warningSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.warning),
            ),
            child: Text(
              'Complete your mobile number and residential address before creating waste reports.',
              style: TextStyle(color: p.warningInk, fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.dangerSoft, borderRadius: BorderRadius.circular(12)),
            child: Text(_error, style: TextStyle(color: p.dangerInk, fontWeight: FontWeight.w600)),
          ),
        ],
        const SizedBox(height: 16),
        SurfaceCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Account Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _firstName,
                  decoration: const InputDecoration(labelText: 'First Name'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _lastName,
                  decoration: const InputDecoration(labelText: 'Last Name'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: ['Female', 'Male', 'Other'].map((g) {
                    return ChoiceChip(
                      label: Text(g),
                      selected: _gender == g,
                      onSelected: (_) => setState(() => _gender = g),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _mobile,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Mobile Number'),
                  validator: (v) =>
                      !RegExp(r'^\d{10,15}$').hasMatch(v?.trim() ?? '') ? 'Enter 10-15 digits' : null,
                ),
                const SizedBox(height: 12),
                AddressAutocompleteField(
                  controller: _address,
                  labelText: 'Default Address',
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                PrimaryButton(label: 'Save Profile', loading: _saving, onPressed: _save),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SurfaceCard(
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.tune_outlined),
                title: const Text('App Theme & Backend Settings', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/settings'),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.help_outline_rounded),
                title: const Text('Help, SLA Targets & Terms', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/help'),
              ),
              if (user.role == 'user') ...[
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.lock_reset_rounded),
                  title: const Text('Send Firebase Password Reset Email', style: TextStyle(fontWeight: FontWeight.w700)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _sendPasswordReset,
                ),
              ],
              if (user.role != 'admin') ...[
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.delete_forever_outlined, color: p.dangerInk),
                  title: Text('Delete Account', style: TextStyle(fontWeight: FontWeight.w700, color: p.dangerInk)),
                  onTap: _deleteAccount,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
