import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/nature_logo.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import 'auth_controller.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _address = TextEditingController();

  String _gender = 'Other';

  bool _passwordObscured = true;
  bool _loading = false;
  String _error = '';

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _mobile.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      await context.read<AuthController>().signup(
            firstName: _firstName.text.trim(),
            lastName: _lastName.text.trim(),
            gender: _gender,
              mobile: _mobile.text.trim(),
              email: _email.text.trim(),
              password: _password.text,
              address: _address.text.trim(),
          );
      if (mounted) {
        context.go('/dashboard');
      }
    } catch (e) {
      setState(() {
        _error = _cleanError(e.toString());
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  String _cleanError(String value) {
    final idx = value.indexOf(' (HTTP');
    return idx == -1 ? value : value.substring(0, idx);
  }

  bool _isValidEmail(String value) {
    final parts = value.trim().split('@');
    if (parts.length != 2) return false;
    return parts[0].isNotEmpty && parts[1].isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GlassCard(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const NatureLogo(size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Smart Waste',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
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
                            initialValue: _gender,
                            decoration: const InputDecoration(labelText: 'Gender'),
                            items: const [
                              DropdownMenuItem(value: 'Male', child: Text('Male')),
                              DropdownMenuItem(value: 'Female', child: Text('Female')),
                              DropdownMenuItem(value: 'Other', child: Text('Other')),
                            ],
                            onChanged: (value) => setState(() => _gender = value ?? 'Other'),
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: TextFormField(
                            controller: _mobile,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(labelText: 'Mobile'),
                            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(labelText: 'Email'),
                            validator: (v) {
                              final value = (v ?? '').trim();
                              if (value.isEmpty) return 'Required';
                              if (!_isValidEmail(value)) return 'Invalid email format.';
                              return null;
                            },
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: TextFormField(
                            controller: _password,
                            obscureText: _passwordObscured,
                            enableSuggestions: false,
                            autocorrect: false,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              suffixIcon: IconButton(
                                tooltip: _passwordObscured ? 'Show password' : 'Hide password',
                                onPressed: () => setState(() => _passwordObscured = !_passwordObscured),
                                icon: Icon(
                                  _passwordObscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (v) {
                              if ((v ?? '').isEmpty) return 'Required';
                              if ((v ?? '').length < 6) return 'Min 6 characters';
                              return null;
                            },
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: TextFormField(
                            controller: _confirmPassword,
                            obscureText: _passwordObscured,
                            enableSuggestions: false,
                            autocorrect: false,
                            decoration: InputDecoration(
                              labelText: 'Confirm password',
                              suffixIcon: IconButton(
                                tooltip: _passwordObscured ? 'Show password' : 'Hide password',
                                onPressed: () => setState(() => _passwordObscured = !_passwordObscured),
                                icon: Icon(
                                  _passwordObscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (v) {
                              if ((v ?? '').isEmpty) return 'Required';
                              if (v != _password.text) return 'Passwords do not match';
                              return null;
                            },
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
                    if (_error.isNotEmpty)
                      Text(_error, style: TextStyle(color: scheme.error)),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: 'Create account',
                      loading: _loading,
                      icon: Icons.person_add_alt_1,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _loading ? null : () => context.go('/login'),
                      child: const Text('Already have an account? Sign in'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
