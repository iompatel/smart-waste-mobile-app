import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../features/auth/auth_controller.dart';
import '../../models/user.dart';
import '../../services/portal_api.dart';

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
  String? _gender;
  final _mobile = TextEditingController();
  final _address = TextEditingController();
  String? _profileImage;

  bool _loading = false;
  String _error = '';

  bool _hasPlaceholderMobile(String value) {
    final mobile = value.trim();
    return mobile.isEmpty || RegExp(r'^0+$').hasMatch(mobile);
  }

  bool _hasPlaceholderAddress(String value) {
    final address = value.trim().toLowerCase();
    return address.isEmpty || address == 'firebase auth user' || address == 'google auth user';
  }

  bool _needsContactDetails() {
    final hasGender = _gender != null && _gender!.trim().isNotEmpty;
    return !hasGender || _hasPlaceholderMobile(_mobile.text) || _hasPlaceholderAddress(_address.text);
  }

  @override
  void initState() {
    super.initState();
    _hydrate(context.read<AuthController>().currentUser);
  }

  void _hydrate(User? user) {
    if (user == null) return;
    _firstName.text = user.firstName;
    _lastName.text = user.lastName;
    _gender = user.gender.isEmpty ? null : user.gender;
    _mobile.text = user.mobile;
    _address.text = user.address;
    _profileImage = user.profileImage;

    if (_firstName.text.trim().isEmpty && _lastName.text.trim().isEmpty) {
      final displayName = fb_auth.FirebaseAuth.instance.currentUser?.displayName ?? '';
      final nameParts =
          displayName.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
      if (nameParts.isNotEmpty) {
        _firstName.text = nameParts.first;
        _lastName.text = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';
      }
    }
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _mobile.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final api = context.read<PortalApi>();
    final auth = context.read<AuthController>();

    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      final me = await api.getMe();
      await auth.setCurrentUser(me);
      if (!mounted) return;
      _hydrate(me);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final api = context.read<PortalApi>();
    final auth = context.read<AuthController>();
    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      final updated = await api.updateMe({
        'firstName': _firstName.text.trim(),
        'lastName': _lastName.text.trim(),
        'gender': _gender ?? '',
        'mobile': _mobile.text.trim(),
        'address': _address.text.trim(),
        'profileImage': _profileImage,
      });
      await auth.setCurrentUser(updated);
      _hydrate(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated')),
      );
      final target = updated.role == 'admin' ? '/admin-panel' : '/dashboard';
      context.go(target);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _deleteAccount() async {
    final auth = context.read<AuthController>();
    final portalApi = context.read<PortalApi>();
    final messenger = ScaffoldMessenger.of(context);
    final user = auth.currentUser;
    if (user == null) return;

    final controller = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete profile?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Type your ID to confirm: ${user.id}'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Your ID'),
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

    if (confirm != true) return;

    if (controller.text.trim() != user.id.toString()) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('ID mismatch. Account not deleted.')),
      );
      return;
    }

    try {
      await portalApi.deleteMyAccount();
      await auth.logout();
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Account deleted.')),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final base64 = base64Encode(bytes);
    final mime = _guessMime(file.name);
    setState(() {
      _profileImage = 'data:$mime;base64,$base64';
    });
  }

  String _guessMime(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Uint8List? _decodeImage(String? dataUrl) {
    if (dataUrl == null || dataUrl.isEmpty) return null;
    final parts = dataUrl.split(',');
    if (parts.length < 2) return null;
    try {
      return base64Decode(parts.last);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().currentUser;
    final imageBytes = _decodeImage(_profileImage);
    final needsProfile = _needsContactDetails();

    if (user == null) {
      return const Center(child: Text('No user session.'));
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Profile',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _loading ? null : _refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (needsProfile)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Complete your profile to continue.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          if (needsProfile) const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Profile Photo',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                          backgroundImage: imageBytes == null ? null : MemoryImage(imageBytes),
                          child: imageBytes == null
                              ? const Icon(Icons.person_outline, size: 36)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        FilledButton.tonalIcon(
                          onPressed: () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Gallery'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          onPressed: () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Camera'),
                        ),
                        const Spacer(),
                        if (_profileImage != null && _profileImage!.isNotEmpty)
                          IconButton(
                            tooltip: 'Remove photo',
                            onPressed: () => setState(() => _profileImage = null),
                            icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: 260,
                          child: TextFormField(
                            controller: _firstName,
                            decoration: const InputDecoration(labelText: 'First name'),
                            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: TextFormField(
                            controller: _lastName,
                            decoration: const InputDecoration(labelText: 'Last name'),
                            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: DropdownButtonFormField<String>(
                            value: _gender,
                            decoration: const InputDecoration(labelText: 'Gender'),
                            items: const [
                              DropdownMenuItem(value: 'Male', child: Text('Male')),
                              DropdownMenuItem(value: 'Female', child: Text('Female')),
                              DropdownMenuItem(value: 'Other', child: Text('Other')),
                            ],
                            onChanged: (value) => setState(() => _gender = value),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) return 'Required';
                              return null;
                            },
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: TextFormField(
                            controller: _mobile,
                            decoration: const InputDecoration(labelText: 'Mobile'),
                            keyboardType: TextInputType.phone,
                            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                          ),
                        ),
                        SizedBox(
                          width: 532,
                          child: TextFormField(
                            controller: _address,
                            decoration: const InputDecoration(labelText: 'Address'),
                            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Email: ${user.email}'),
                    Text('Role: ${user.role.toUpperCase()}'),
                    const SizedBox(height: 12),
                    if (_error.isNotEmpty)
                      Text(_error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _loading ? null : _save,
                      icon: _loading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2))
                          : const Icon(Icons.save_outlined),
                      label: const Text('Save changes'),
                    ),
                    if (user.role != 'admin') ...[
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.error,
                          foregroundColor: Theme.of(context).colorScheme.onError,
                        ),
                        onPressed: _loading ? null : _deleteAccount,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete profile'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
