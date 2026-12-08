import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import 'auth_controller.dart';

/// 3-Step Citizen Sign Up flow (`03` & `04`) with live Firebase verification polling.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();

  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _address = TextEditingController();

  String _gender = 'Other';
  int _step = 0; // 0: Personal, 1: Credentials & Address, 2: Email Verification
  bool _passwordObscured = true;
  bool _loading = false;
  bool _resending = false;
  String _error = '';
  String _info = '';
  String _pendingEmail = '';
  Timer? _pollTimer;

  @override
  void dispose() {
    _pollTimer?.cancel();
    _firstName.dispose();
    _lastName.dispose();
    _mobile.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _address.dispose();
    super.dispose();
  }

  bool get _hasMinLen => _password.text.length >= 8;
  bool get _hasUpper => RegExp(r'[A-Z]').hasMatch(_password.text);
  bool get _hasSpecial => RegExp(r'[^A-Za-z0-9\s]').hasMatch(_password.text);

  void _nextFromStep1() {
    if (!_step1Key.currentState!.validate()) return;
    setState(() {
      _error = '';
      _step = 1;
    });
  }

  Future<void> _submitRegistration() async {
    if (!_step2Key.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = '';
      _info = '';
    });

    try {
      final auth = context.read<AuthController>();
      final result = await auth.signup(
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        gender: _gender,
        mobile: _mobile.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        address: _address.text.trim(),
      );

      if (!mounted) return;
      if (result.completed) {
        context.go('/dashboard');
        return;
      }

      setState(() {
        _pendingEmail = result.email;
        _step = 2;
      });
      _startVerificationPolling();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startVerificationPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (!mounted || _step != 2) return;
      try {
        final auth = context.read<AuthController>();
        final verified = await auth.checkEmailVerified();
        if (verified && mounted) {
          _pollTimer?.cancel();
          await _completeSignup();
        }
      } catch (_) {}
    });
  }

  Future<void> _completeSignup() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      await context.read<AuthController>().completeSignup();
      if (!mounted) return;
      _pollTimer?.cancel();
      context.go('/dashboard');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resendEmail() async {
    setState(() {
      _resending = true;
      _error = '';
      _info = '';
    });
    try {
      await context.read<AuthController>().resendVerification();
      if (!mounted) return;
      setState(() => _info = 'Verification email sent again to $_pendingEmail.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Citizen Account'),
        leading: IconButton(
          onPressed: () {
            if (_step == 1) {
              setState(() => _step = 0);
            } else {
              context.go('/login');
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _StepProgressHeader(step: _step),
                  const SizedBox(height: 16),
                  if (_error.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.dangerSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _error,
                        style: TextStyle(color: p.dangerInk, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_info.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.successSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _info,
                        style: TextStyle(color: p.successInk, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_step == 0) _buildStep1(p),
                  if (_step == 1) _buildStep2(p),
                  if (_step == 2) _buildStep3(p),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(AppPalette p) {
    return GlassCard(
      child: Form(
        key: _step1Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '1 · Resident Identity',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Field operatives use your contact details to coordinate pickups cleanly.',
              style: TextStyle(color: p.mutedFg, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _firstName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'First Name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your first name.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _lastName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Last Name',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your last name.' : null,
            ),
            const SizedBox(height: 12),
            Text(
              'Gender',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.mutedFg),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['Female', 'Male', 'Other'].map((option) {
                final active = _gender == option;
                return ChoiceChip(
                  label: Text(option),
                  selected: active,
                  onSelected: (_) => setState(() => _gender = option),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _mobile,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Mobile Number (10-15 digits)',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) {
                final clean = v?.trim() ?? '';
                if (!RegExp(r'^\d{10,15}$').hasMatch(clean)) {
                  return 'Enter a valid 10 to 15 digit mobile number.';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            PrimaryButton(label: 'Continue', onPressed: _nextFromStep1),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2(AppPalette p) {
    return GlassCard(
      child: Form(
        key: _step2Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '2 · Account & Service Address',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: (v) {
                final clean = v?.trim() ?? '';
                if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(clean)) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Pickup / Residential Address',
                prefixIcon: Icon(Icons.home_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your pickup address.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: _passwordObscured,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _passwordObscured = !_passwordObscured),
                  icon: Icon(_passwordObscured ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
              ),
              validator: (v) {
                if (!_hasMinLen || !_hasUpper || !_hasSpecial) {
                  return 'Password must meet all requirements below.';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _RuleCheck(met: _hasMinLen, label: '8+ characters'),
                _RuleCheck(met: _hasUpper, label: '1 uppercase'),
                _RuleCheck(met: _hasSpecial, label: '1 special symbol'),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmPassword,
              obscureText: _passwordObscured,
              decoration: const InputDecoration(
                labelText: 'Confirm Password',
                prefixIcon: Icon(Icons.verified_user_outlined),
              ),
              validator: (v) => v != _password.text ? 'Passwords do not match.' : null,
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Send Verification Link',
              icon: Icons.mark_email_read_outlined,
              loading: _loading,
              onPressed: _submitRegistration,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep3(AppPalette p) {
    return GlassCard(
      backgroundColor: p.heroStart,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: p.brand.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.mark_email_unread_rounded, color: p.brandInk, size: 34),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Verify Your Email',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'We sent a Firebase verification link to $_pendingEmail. Open your inbox, tap the link, and return here — we check automatically every 4 seconds.',
            style: TextStyle(fontSize: 13.5, color: p.mutedFg, height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: "I've Verified — Complete Signup",
            icon: Icons.check_circle_outline_rounded,
            loading: _loading,
            onPressed: _completeSignup,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _resending ? null : _resendEmail,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(_resending ? 'Resending...' : 'Resend Verification Email'),
          ),
        ],
      ),
    );
  }
}

class _StepProgressHeader extends StatelessWidget {
  const _StepProgressHeader({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    const labels = ['Personal', 'Security', 'Verify'];
    return Row(
      children: List.generate(3, (index) {
        final done = index < step;
        final active = index == step;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == 2 ? 0 : 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 6,
                  decoration: BoxDecoration(
                    color: done
                        ? p.brand
                        : active
                            ? p.primary
                            : p.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  labels[index],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: active || done ? FontWeight.w700 : FontWeight.w500,
                    color: active ? p.fg : p.mutedFg,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _RuleCheck extends StatelessWidget {
  const _RuleCheck({required this.met, required this.label});

  final bool met;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 14,
          color: met ? p.successInk : p.mutedFg,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: met ? p.successInk : p.mutedFg,
            fontWeight: met ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
