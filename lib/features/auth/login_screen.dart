import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/app_flavor.dart';
import '../../app/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/nature_logo.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/api_exception.dart';
import '../worker/worker_duty_controller.dart';
import 'auth_controller.dart';

/// Role-dedicated Login screen redesigned separately for SmartWaste Citizen, Worker, and Admin apps.
/// All three apps connect cleanly to the shared SmartWasteWebPortal, MongoDB cluster, and Firebase backend.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _gatewayUserController = TextEditingController();
  final _gatewayPassController = TextEditingController();

  bool _passwordObscured = true;
  bool _loading = false;
  bool _googleLoading = false;
  bool _resendingVerification = false;
  bool _emailNeedsVerification = false;
  bool _showGatewayFields = false;
  String _error = '';
  String _info = '';

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _gatewayUserController.dispose();
    _gatewayPassController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = '';
      _info = '';
      _emailNeedsVerification = false;
    });

    final auth = context.read<AuthController>();
    final duty = context.read<WorkerDutyController>();
    try {
      switch (AppFlavorConfig.current) {
        case AppFlavor.citizen:
          await auth.login(
            email: _identifierController.text.trim(),
            password: _passwordController.text,
          );
          if (mounted) {
            context.go(auth.needsContactDetails() ? '/profile' : '/dashboard');
          }
          break;
        case AppFlavor.worker:
          await auth.workerLogin(
            identifier: _identifierController.text.trim(),
            password: _passwordController.text,
          );
          await duty.syncFromUser(auth);
          if (mounted) context.go('/dashboard');
          break;
        case AppFlavor.admin:
          await auth.adminLogin(
            email: _identifierController.text.trim(),
            password: _passwordController.text,
            gatewayUsername: _gatewayUserController.text.trim(),
            gatewayPassword: _gatewayPassController.text,
          );
          if (mounted) context.go('/admin-panel');
          break;
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      final needsVerify = e.code == 'EMAIL_NOT_VERIFIED';
      final needsGateway = AppFlavorConfig.isAdmin &&
          (e.code == 'GATEWAY_AUTH_REQUIRED' ||
              (e.statusCode == 401 && e.message.toLowerCase().contains('gateway')));
      setState(() {
        _emailNeedsVerification = needsVerify;
        if (needsGateway) _showGatewayFields = true;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _error = '';
      _info = '';
      _emailNeedsVerification = false;
    });
    try {
      final auth = context.read<AuthController>();
      await auth.loginWithGoogle();
      if (mounted && auth.isAuthenticated) {
        context.go(auth.needsContactDetails() ? '/profile' : '/dashboard');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  Future<void> _resendVerificationEmail() async {
    setState(() {
      _resendingVerification = true;
      _error = '';
      _info = '';
    });
    try {
      await context.read<AuthController>().resendVerification();
      if (!mounted) return;
      setState(() {
        _info = 'Verification link sent. Open your inbox, click it, then sign in again.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _resendingVerification = false);
    }
  }

  Future<void> _completeAfterVerify() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final auth = context.read<AuthController>();
      await auth.completeSignup();
      if (mounted && auth.isAuthenticated) {
        context.go(auth.needsContactDetails() ? '/profile' : '/dashboard');
      }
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
    final flavor = AppFlavorConfig.current;
    final isCitizen = flavor == AppFlavor.citizen;
    final isWorker = flavor == AppFlavor.worker;
    final isAdmin = flavor == AppFlavor.admin;

    final heroTitle = switch (flavor) {
      AppFlavor.citizen => 'Citizen Sign In',
      AppFlavor.worker => 'Worker Field Login',
      AppFlavor.admin => 'Admin Command Sign In',
    };
    final heroSubtitle = switch (flavor) {
      AppFlavor.citizen => 'Sign in with email or Google to report issues, hire crew & track live.',
      AppFlavor.worker => 'Sign in with your numeric Operative ID or assigned work email.',
      AppFlavor.admin => 'Authenticated gateway to live fleet radar, leaves & municipal registers.',
    };

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: AppTheme.brandHeroGradient(flavor),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 26, 24, 34),
                  child: Column(
                    children: [
                      const NatureLogo(size: 78, inverted: true),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                        ),
                        child: Text(
                          AppFlavorConfig.portalBadge,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        AppFlavorConfig.appTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppFlavorConfig.splashTagline,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GlassCard(
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                heroTitle,
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                heroSubtitle,
                                style: TextStyle(fontSize: 13.5, color: p.mutedFg, height: 1.38),
                              ),
                              const SizedBox(height: 18),
                              if (_error.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _emailNeedsVerification ? p.warningSoft : p.dangerSoft,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _emailNeedsVerification
                                          ? p.warning.withValues(alpha: 0.45)
                                          : p.danger.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _error,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: _emailNeedsVerification ? p.warningInk : p.dangerInk,
                                        ),
                                      ),
                                      if (_emailNeedsVerification) ...[
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: [
                                            OutlinedButton(
                                              onPressed: _resendingVerification
                                                  ? null
                                                  : _resendVerificationEmail,
                                              child: Text(
                                                _resendingVerification
                                                    ? 'Sending...'
                                                    : 'Resend Link',
                                              ),
                                            ),
                                            FilledButton(
                                              onPressed: _loading ? null : _completeAfterVerify,
                                              child: const Text("I've Verified"),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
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
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: p.successInk,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                              TextFormField(
                                controller: _identifierController,
                                keyboardType:
                                    isWorker ? TextInputType.text : TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText: isWorker ? 'Worker ID or Email' : 'Email Address',
                                  hintText:
                                      isWorker ? 'e.g. 104 or worker@city.gov' : 'name@example.com',
                                  prefixIcon: Icon(
                                    isWorker ? Icons.badge_outlined : Icons.mail_outline_rounded,
                                  ),
                                ),
                                validator: (val) {
                                  final clean = val?.trim() ?? '';
                                  if (clean.isEmpty) {
                                    return isWorker
                                        ? 'Enter your Worker ID or email.'
                                        : 'Enter your email address.';
                                  }
                                  if (!isWorker && !clean.contains('@')) {
                                    return 'Enter a valid email address.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _passwordObscured,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    tooltip:
                                        _passwordObscured ? 'Show password' : 'Hide password',
                                    onPressed: () {
                                      setState(() => _passwordObscured = !_passwordObscured);
                                    },
                                    icon: Icon(
                                      _passwordObscured
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                                validator: (val) =>
                                    (val == null || val.isEmpty) ? 'Enter your password.' : null,
                              ),
                              if (isAdmin) ...[
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    onPressed: () {
                                      setState(() => _showGatewayFields = !_showGatewayFields);
                                    },
                                    icon: Icon(
                                      _showGatewayFields
                                          ? Icons.expand_less
                                          : Icons.shield_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _showGatewayFields
                                          ? 'Hide Edge Gateway Credentials'
                                          : 'Edge Gateway Basic Auth (Cloudflare)',
                                    ),
                                  ),
                                ),
                                if (_showGatewayFields) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: p.subtleCard,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: p.border),
                                    ),
                                    child: Column(
                                      children: [
                                        TextFormField(
                                          controller: _gatewayUserController,
                                          decoration: const InputDecoration(
                                            labelText: 'Gateway Username (Optional)',
                                            hintText: 'admin (default)',
                                            prefixIcon: Icon(Icons.vpn_key_outlined, size: 18),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        TextFormField(
                                          controller: _gatewayPassController,
                                          obscureText: true,
                                          decoration: const InputDecoration(
                                            labelText: 'Gateway Password',
                                            prefixIcon: Icon(Icons.password_outlined, size: 18),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                              if (isCitizen) ...[
                                const SizedBox(height: 4),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => context.go('/forgot-password'),
                                    child: const Text('Forgot password?'),
                                  ),
                                ),
                              ] else
                                const SizedBox(height: 16),
                              PrimaryButton(
                                backgroundColor: isWorker ? p.primary : (isAdmin ? p.primary : p.brand),
                                label: isWorker
                                    ? 'Sign In to Field Cockpit'
                                    : isAdmin
                                        ? 'Open City Command'
                                        : 'Sign In',
                                icon: isWorker
                                    ? Icons.local_shipping_outlined
                                    : isAdmin
                                        ? Icons.admin_panel_settings_outlined
                                        : Icons.login_rounded,
                                loading: _loading,
                                onPressed: _submit,
                              ),
                              if (isCitizen) ...[
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(child: Divider(color: p.border)),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      child: Text(
                                        'or continue with',
                                        style: TextStyle(fontSize: 12, color: p.mutedFg),
                                      ),
                                    ),
                                    Expanded(child: Divider(color: p.border)),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                OutlinedButton.icon(
                                  onPressed: _googleLoading ? null : _loginWithGoogle,
                                  icon: _googleLoading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.g_mobiledata_rounded, size: 26),
                                  label: const Text('Continue with Google'),
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'New resident? ',
                                      style: TextStyle(color: p.mutedFg, fontSize: 13.5),
                                    ),
                                    TextButton(
                                      onPressed: () => context.go('/signup'),
                                      child: const Text('Create Citizen Account'),
                                    ),
                                  ],
                                ),
                              ],
                              if (isWorker) ...[
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    color: p.subtleCard,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'Field operative credentials are provisioned by your Municipal Admin desk.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 12, color: p.mutedFg),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Icon(Icons.cloud_done_outlined, size: 15, color: p.mutedFg),
                          Text(
                            'Connected · SmartWasteWebPortal · MongoDB · Firebase',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11.5, color: p.mutedFg, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
