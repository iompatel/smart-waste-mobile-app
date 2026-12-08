import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/civic_ui.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/portal_api.dart';

/// Create Citizen or Field Worker account matching `/api/users` strong password + confirmPassword rules.
class AdminCreateAccountScreen extends StatefulWidget {
  const AdminCreateAccountScreen({super.key, required this.managedRole});

  final String managedRole;

  @override
  State<AdminCreateAccountScreen> createState() => _AdminCreateAccountScreenState();
}

class _AdminCreateAccountScreenState extends State<AdminCreateAccountScreen> {
  static const _skillOptions = ['Plastic', 'Organic', 'E-Waste', 'Construction', 'Hazardous', 'Mixed Bulk'];

  final _formKey = GlobalKey<FormState>();
  final _explicitId = TextEditingController();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _address = TextEditingController();
  String _gender = 'Other';
  final Set<String> _skills = {'Plastic', 'Organic'};

  bool _passwordObscured = true;
  bool _saving = false;
  String _error = '';

  @override
  void dispose() {
    _explicitId.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _mobile.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _address.dispose();
    super.dispose();
  }

  bool get _hasStrongPassword =>
      RegExp(r'^(?=.*[A-Z])(?=.*[^A-Za-z0-9\s]).{8,}$').hasMatch(_password.text);

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = '';
    });

    try {
      final isWorker = widget.managedRole == 'worker';
      final explicitIdText = _explicitId.text.trim();
      await context.read<PortalApi>().createUser({
        if (isWorker && explicitIdText.isNotEmpty) 'id': int.parse(explicitIdText),
        'firstName': _firstName.text.trim(),
        'lastName': _lastName.text.trim(),
        'gender': _gender,
        'mobile': _mobile.text.trim(),
        'email': _email.text.trim(),
        'password': _password.text,
        'confirmPassword': _confirmPassword.text,
        'role': widget.managedRole,
        'address': _address.text.trim(),
        if (isWorker) 'workerSkills': _skills.toList(),
      });
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final isWorker = widget.managedRole == 'worker';
    final title = isWorker ? 'Create Field Worker' : 'Create Citizen Account';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: SurfaceCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: p.dangerSoft, borderRadius: BorderRadius.circular(12)),
                    child: Text(_error, style: TextStyle(color: p.dangerInk, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 12),
                ],
                if (isWorker) ...[
                  TextFormField(
                    controller: _explicitId,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Operative ID (Optional numeric badge ID)',
                      hintText: 'Leave blank for auto-assigned ID',
                    ),
                    validator: (v) {
                      final clean = v?.trim() ?? '';
                      if (clean.isEmpty) return null;
                      final parsed = int.tryParse(clean);
                      if (parsed == null || parsed <= 0) return 'Enter a positive numeric ID';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                ],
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
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email Address'),
                  validator: (v) =>
                      (v == null || !v.trim().contains('@')) ? 'Enter a valid email' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  decoration: const InputDecoration(labelText: 'Address'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                if (isWorker) ...[
                  const SizedBox(height: 14),
                  Text('Assigned Waste Skills', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.mutedFg)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _skillOptions.map((skill) {
                      final selected = _skills.contains(skill);
                      return FilterChip(
                        label: Text(skill),
                        selected: selected,
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              _skills.add(skill);
                            } else {
                              _skills.remove(skill);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: _passwordObscured,
                  decoration: InputDecoration(
                    labelText: 'Password (8+ chars, 1 uppercase, 1 symbol)',
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _passwordObscured = !_passwordObscured),
                      icon: Icon(_passwordObscured ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                  validator: (_) =>
                      _hasStrongPassword ? null : 'Must be 8+ chars with 1 uppercase & 1 symbol',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmPassword,
                  obscureText: _passwordObscured,
                  decoration: const InputDecoration(labelText: 'Confirm Password'),
                  validator: (v) => v != _password.text ? 'Passwords must match' : null,
                ),
                const SizedBox(height: 18),
                PrimaryButton(label: title, loading: _saving, onPressed: _create),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
