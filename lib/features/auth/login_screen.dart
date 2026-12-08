import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/nature_logo.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/api_exception.dart';
import '../worker/worker_duty_controller.dart';
import 'auth_controller.dart';

enum _LoginPortal { citizen, worker, admin }

/// Unified Calm Civic Utility Sign-In supporting Citizen (`02`), Worker (`05`), and Admin (`06`).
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

  _LoginPortal _portal = _LoginPortal.citizen;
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
      switch (_portal) {
        case _LoginPortal.citizen:
          await auth.login(
            email: _identifierController.text.trim(),
            password: _passwordController.text,
          );
          if (mounted) {
            context.go(auth.needsContactDetails() ? '/profile' : '/dashboard');
          }
          break;
        case _LoginPortal.worker:
          await auth.workerLogin(
            identifier: _identifierController.text.trim(),
            password: _passwordController.text,
          );
          await duty.syncFromUser(auth);
          if (mounted) context.go('/dashboard');
          break;
        case _LoginPortal.admin:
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
      final needsGateway = _portal == _LoginPortal.admin &&
          e.statusCode == 401 &&
          e.message.toLowerCase().contains('gateway');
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
    final isWorker = _portal == _LoginPortal.worker;
    final isAdmin = _portal == _LoginPortal.admin;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              isAdmin ? p.adminHeroStart : p.heroStart,
              p.bg,
            ],
            stops: const [0, 0.36],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const NatureLogo(size: 52),
                        const SizedBox(width: 14),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Smart Waste',
                                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.4,
                                    ),
                              ),
                              Text(
                                isWorker
                                    ? 'Field Operative Console'
                                    : isAdmin
                                        ? 'Command Administration'
                                        : 'Civic Cleanup Portal',
                                style: TextStyle(fontSize: 13, color: p.mutedFg, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _PortalTabs(
                      selected: _portal,
                      onSelect: (next) {
                        setState(() {
                          _portal = next;
                          _error = '';
                          _info = '';
                          _emailNeedsVerification = false;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    GlassCard(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              isWorker
                                  ? 'Worker Field Login'
                                  : isAdmin
                                      ? 'Admin Command Sign In'
                                      : 'Welcome back',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isWorker
                                  ? 'Sign in with your Operative numeric ID or assigned work email.'
                                  : isAdmin
                                      ? 'Connects to the protected Admin session gateway.'
                                      : 'Sign in with Firebase email or Google to report bins & track trucks live.',
                              style: TextStyle(fontSize: 13.5, color: p.mutedFg, height: 1.35),
                            ),
                            const SizedBox(height: 18),
                            if (_error.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _emailNeedsVerification ? p.warningSoft : p.dangerSoft,
                                  borderRadius: BorderRadius.circular(12),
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
                                            onPressed: _resendingVerification ? null : _resendVerificationEmail,
                                            child: Text(
                                              _resendingVerification ? 'Sending...' : 'Resend Link',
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
                                  borderRadius: BorderRadius.circular(12),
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
                                hintText: isWorker ? 'e.g. 104 or worker@city.gov' : 'name@example.com',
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
                                  tooltip: _passwordObscured ? 'Show password' : 'Hide password',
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
                            if (!isWorker && !isAdmin) ...[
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
                              label: isWorker
                                  ? 'Sign In to Field Cockpit'
                                  : isAdmin
                                      ? 'Open Admin Command'
                                      : 'Sign In',
                              icon: isWorker
                                  ? Icons.local_shipping_outlined
                                  : isAdmin
                                      ? Icons.admin_panel_settings_outlined
                                      : Icons.login_rounded,
                              loading: _loading,
                              onPressed: _submit,
                            ),
                            if (_portal == _LoginPortal.citizen) ...[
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
                              const SizedBox(height: 16),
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
                          ],
                        ),
                      ),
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

class _PortalTabs extends StatelessWidget {
  const _PortalTabs({required this.selected, required this.onSelect});

  final _LoginPortal selected;
  final void Function(_LoginPortal next) onSelect;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.subtleCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          _tab(context, _LoginPortal.citizen, 'Citizen', Icons.person_outline_rounded),
          _tab(context, _LoginPortal.worker, 'Worker', Icons.engineering_outlined),
          _tab(context, _LoginPortal.admin, 'Admin', Icons.shield_outlined),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, _LoginPortal item, String label, IconData icon) {
    final p = AppTheme.paletteOf(context);
    final active = selected == item;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => onSelect(item),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? p.card : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: active ? p.primary : p.mutedFg),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: active ? p.fg : p.mutedFg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
