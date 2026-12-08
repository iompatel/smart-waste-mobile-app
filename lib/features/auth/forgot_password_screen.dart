import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/nature_logo.dart';
import '../../core/widgets/primary_button.dart';
import 'auth_controller.dart';

/// Firebase password reset screen (`04`).
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;
  String _message = '';
  String _error = '';

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = '';
      _message = '';
    });

    try {
      final msg = await context.read<AuthController>().requestPasswordReset(
            email: _email.text.trim(),
          );
      if (!mounted) return;
      setState(() => _message = msg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reset Password'),
        leading: IconButton(
          onPressed: () => context.go('/login'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: GlassCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const NatureLogo(size: 42),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Recover your account',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Enter your registered Citizen email address to receive a Firebase password reset link.',
                        style: TextStyle(color: p.mutedFg, fontSize: 13.5, height: 1.4),
                      ),
                      const SizedBox(height: 16),
                      if (_error.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.dangerSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(_error, style: TextStyle(color: p.dangerInk, fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_message.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.successSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(_message, style: TextStyle(color: p.successInk, fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          prefixIcon: Icon(Icons.mail_outline_rounded),
                        ),
                        validator: (v) =>
                            (v == null || !v.trim().contains('@')) ? 'Enter a valid email address.' : null,
                      ),
                      const SizedBox(height: 18),
                      PrimaryButton(
                        label: 'Send Reset Email',
                        icon: Icons.send_rounded,
                        loading: _loading,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
