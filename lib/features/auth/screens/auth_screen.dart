import 'package:flow_app/core/widgets/abode_toast.dart';
import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/router/app_router.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/flow_logo.dart';
import '../providers/auth_notifier.dart';

// ── Always-dark palette (auth never uses light mode) ─────────────────────────
const _bg      = Color(0xFF0C0C0E);
const _surface = Color(0xFF141416);
const _card    = Color(0xFF1C1C1E);
const _border  = Color(0xFF2A2A2E);
const _text    = Color(0xFFF0F0EE);
const _sub     = Color(0xFF888888);
const _muted   = Color(0xFF555558);
const _green   = Color(0xFF22C55E);

class AuthScreen extends ConsumerStatefulWidget {
  final String? initialRole;
  final String initialMode;

  const AuthScreen({
    super.key,
    this.initialRole,
    this.initialMode = 'signup',
  });

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen>
    with SingleTickerProviderStateMixin {
  late String _mode;
  String? _selectedRole;
  bool _showPassword = false;
  bool _showRoleError = false;

  final _formKey = GlobalKey<FormState>();
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl     = TextEditingController();

  late final AnimationController _expandCtrl;
  late final Animation<double> _expandAnim;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _selectedRole = widget.initialRole;
    _expandCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: _mode == 'signup' ? 1.0 : 0.0,
    );
    _expandAnim =
        CurvedAnimation(parent: _expandCtrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _expandCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  void _switchMode(String mode) {
    if (_mode == mode) return;
    setState(() => _mode = mode);
    if (mode == 'signup') {
      _expandCtrl.forward();
    } else {
      _expandCtrl.reverse();
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_mode == 'signup' && _selectedRole == null) {
      setState(() => _showRoleError = true);
      return;
    }
    final notifier = ref.read(authNotifierProvider.notifier);
    if (_mode == 'signup') {
      await notifier.signUp(
        email:    _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        fullName: _nameCtrl.text.trim(),
        role:     _selectedRole!,
      );
    } else {
      await notifier.signIn(
        email:    _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
    }
    final state = ref.read(authNotifierProvider);
    if (!mounted) return;
    if (state.status == AuthStatus.success) {
      if (_mode == 'signup') _showSnack('Welcome to Abode!');
      ref.read(authNotifierProvider.notifier).reset();
      context.go(AppRoutes.dashboard);
    } else if (state.status == AuthStatus.confirmEmail) {
      ref.read(authNotifierProvider.notifier).reset();
      _switchMode('signin');
      _showSnack('Check your inbox and confirm your email, then sign in.');
    } else if (state.status == AuthStatus.error) {
      _showSnack(state.errorMessage ?? 'An error occurred.', isError: true);
      ref.read(authNotifierProvider.notifier).reset();
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  void _showForgotPassword() {
    final emailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    bool sent = false;
    bool loading = false;
    String? error;
    showAdaptiveSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => SafeArea(
          top: false,
          child: Container(
            margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _border),
            ),
            padding: EdgeInsets.fromLTRB(
                24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.lock_reset_outlined, color: _green, size: 24),
              ),
              const SizedBox(height: 12),
              const Text('Reset password',
                  style: TextStyle(color: _text, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(
                sent
                    ? 'Check your inbox — we sent a reset link.'
                    : 'Enter your email and we\'ll send a reset link.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _sub, fontSize: 13, height: 1.4),
              ),
              if (!sent) ...[
                const SizedBox(height: 20),
                AppTextField(
                  controller: emailCtrl,
                  label: 'Email',
                  hint: 'you@example.com',
                  prefixIcon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!,
                      style: const TextStyle(color: Color(0xFFEF4444), fontSize: 12)),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity, height: 50,
                  child: FilledButton(
                    onPressed: loading ? null : () async {
                      if (emailCtrl.text.trim().isEmpty) {
                        setLocal(() => error = 'Please enter your email');
                        return;
                      }
                      setLocal(() { loading = true; error = null; });
                      try {
                        await ref.read(authNotifierProvider.notifier)
                            .sendPasswordReset(emailCtrl.text);
                        setLocal(() { sent = true; loading = false; });
                      } catch (e) {
                        setLocal(() {
                          error = 'Something went wrong — please try again.';
                          loading = false;
                        });
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: loading
                        ? const SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Send reset link',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity, height: 50,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _border),
                      foregroundColor: _sub,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Back to sign in',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    showAbodeToast(context, msg, isError: isError);
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.status == AuthStatus.loading;
    final isDesktop = MediaQuery.of(context).size.width >= 760;

    return Scaffold(
      backgroundColor: _bg,
      body: isDesktop
          ? _buildDesktop(isLoading)
          : _buildMobile(isLoading),
    );
  }

  // ── Desktop: split-pane ────────────────────────────────────────────────────
  Widget _buildDesktop(bool isLoading) {
    return Row(children: [
      // Left brand panel
      Container(
        width: 380,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D1510), Color(0xFF0C0C0E)],
          ),
          border: Border(right: BorderSide(color: _border, width: 0.5)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const FlowLogo(size: 30),
                  const SizedBox(width: 9),
                  const Text('Abode',
                      style: TextStyle(
                          color: _text,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5)),
                ]),
                const Spacer(),
                const Text(
                  'Property\nmanagement,\nsimplified.',
                  style: TextStyle(
                    color: _text,
                    fontSize: 42,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    letterSpacing: -1.8,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Everything landlords, tenants, and contractors need — in one place.',
                  style: TextStyle(color: _sub, fontSize: 14.5, height: 1.55),
                ),
                const SizedBox(height: 36),
                _featureBullet(Icons.home_outlined, 'Manage tenancies end-to-end'),
                const SizedBox(height: 11),
                _featureBullet(Icons.build_outlined, 'Track incidents & maintenance'),
                const SizedBox(height: 11),
                _featureBullet(Icons.description_outlined, 'Handle deposits & check-ins'),
                const SizedBox(height: 11),
                _featureBullet(Icons.chat_bubble_outline_rounded, 'Communicate in one thread'),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border.withValues(alpha: 0.6)),
                  ),
                  child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gas Safety, EICR, EPC and deposit deadlines — tracked automatically, with alerts before anything lapses.',
                          style: TextStyle(
                              color: _text, fontSize: 13, height: 1.5),
                        ),
                        SizedBox(height: 8),
                        Text('Built for the Renters’ Rights Act',
                            style: TextStyle(
                                color: _sub,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ]),
                ),
              ]),
        ),
      ),
      // Right: form
      Expanded(
        child: Container(
          color: _bg,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _buildFormContent(isLoading, showBack: true),
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  // ── Mobile: scrollable form ────────────────────────────────────────────────
  Widget _buildMobile(bool isLoading) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: _buildFormContent(isLoading, showBack: true, mobileHeader: true),
      ),
    );
  }

  // ── Shared form content ────────────────────────────────────────────────────
  Widget _buildFormContent(bool isLoading,
      {bool showBack = false, bool mobileHeader = false}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (showBack)
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            button: true,
            label: 'Back to home',
            child: GestureDetector(
            onTap: () => context.go('/'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: _border, width: 0.5),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 12, color: _sub),
                const SizedBox(width: 4),
                const Text('Back',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _sub)),
              ]),
            ),
          ),
          ),
        ),
      if (mobileHeader) ...[
        const SizedBox(height: 28),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const FlowLogo(size: 36),
          const SizedBox(width: 10),
          const Text('Abode',
              style: TextStyle(
                  color: _text,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5)),
        ]),
      ],
      const SizedBox(height: 32),
      // Headline — fade-through so the old and new strings never double-expose
      _FadeThroughText(
        text: _mode == 'signin' ? 'Welcome back' : 'Create your account',
        style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: _text,
            letterSpacing: -0.8),
      ),
      const SizedBox(height: 5),
      _FadeThroughText(
        text: _mode == 'signin'
            ? 'Sign in to continue'
            : _selectedRole != null
                ? 'Signing up as ${_selectedRole![0].toUpperCase()}${_selectedRole!.substring(1)}'
                : 'Choose your role to get started',
        style: const TextStyle(fontSize: 13.5, color: _sub, height: 1.4),
      ),
      const SizedBox(height: 28),

      // Sign-up / sign-in toggle
      _ModeToggle(mode: _mode, onSwitch: _switchMode),
      const SizedBox(height: 24),

      // Form
      Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Sign-up fields
          SizeTransition(
            sizeFactor: _expandAnim,
            axisAlignment: -1,
            child: FadeTransition(
              opacity: _expandAnim,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.initialRole == null) ...[
                      const Text('I’m a…',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _muted,
                              letterSpacing: 0.5)),
                      const SizedBox(height: 10),
                      _RoleGrid(
                        selected: _selectedRole,
                        onSelect: (r) => setState(() {
                          _selectedRole = r;
                          _showRoleError = false;
                        }),
                      ),
                      if (_showRoleError && _selectedRole == null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: const Text(
                            'Please select a role to continue',
                            style: TextStyle(
                                color: Color(0xFFEF4444), fontSize: 12),
                          ),
                        ),
                      const SizedBox(height: 18),
                    ],
                    AppTextField(
                      controller: _nameCtrl,
                      label: 'Full Name',
                      hint: 'John Doe',
                      prefixIcon: Icons.person_outline,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          _mode == 'signup' && (v == null || v.trim().isEmpty)
                              ? 'Full name is required'
                              : null,
                    ),
                    const SizedBox(height: 14),
                  ]),
            ),
          ),

          AppTextField(
            controller: _emailCtrl,
            label: 'Email',
            hint: 'you@example.com',
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email is required';
              if (!v.contains('@')) return 'Enter a valid email';
              return null;
            },
          ),
          const SizedBox(height: 14),

          AppTextField(
            controller: _passwordCtrl,
            label: 'Password',
            hint: '••••••••',
            prefixIcon: Icons.lock_outline,
            obscureText: !_showPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => isLoading ? null : _submit(),
            suffix: IconButton(
              tooltip: _showPassword ? 'Hide password' : 'Show password',
              icon: Icon(
                _showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: _sub,
              ),
              onPressed: () =>
                  setState(() => _showPassword = !_showPassword),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Password is required';
              if (v.length < 6) return 'Must be at least 6 characters';
              return null;
            },
          ),

          if (_mode == 'signin') ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _showForgotPassword,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Forgot password?',
                    style: TextStyle(
                        color: _green,
                        fontSize: 13,
                        fontWeight: FontWeight.w500)),
              ),
            ),
          ],
          const SizedBox(height: 22),

          // Submit
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: isLoading ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                disabledBackgroundColor: _green.withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13)),
                textStyle: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation(Colors.white)))
                  : Text(_mode == 'signup' ? 'Create account' : 'Sign in'),
            ),
          ),

          if (_mode == 'signup') ...[
            const SizedBox(height: 14),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: const TextStyle(color: _muted, fontSize: 11),
                children: [
                  const TextSpan(text: 'By creating an account you agree to our '),
                  WidgetSpan(
                    child: GestureDetector(
                      onTap: () => _launchUrl('https://useabode.co.uk/terms'),
                      child: Semantics(
                        link: true,
                        label: 'Terms of Service',
                        child: const Text('Terms of Service',
                          style: TextStyle(
                              color: _green,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                  const TextSpan(text: ' and '),
                  WidgetSpan(
                    child: GestureDetector(
                      onTap: () => _launchUrl('https://useabode.co.uk/privacy'),
                      child: Semantics(
                        link: true,
                        label: 'Privacy Policy',
                        child: const Text('Privacy Policy',
                            style: TextStyle(
                                color: _green,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          _FooterSwitch(mode: _mode, onSwitch: _switchMode),
        ]),
      ),
    ]);
  }

  Widget _featureBullet(IconData icon, String text) => Row(children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: _green.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: _green, size: 14),
        ),
        const SizedBox(width: 10),
        Text(text,
            style: const TextStyle(
                color: _sub, fontSize: 13.5, fontWeight: FontWeight.w500)),
      ]);
}

// ─── Fade-through text ────────────────────────────────────────────────────────
/// Swaps a line of text by fading the old string fully out before the new one
/// fades in — never shows two strings overlapping mid-transition.
class _FadeThroughText extends StatelessWidget {
  final String text;
  final TextStyle style;
  const _FadeThroughText({required this.text, required this.style});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      switchOutCurve: const Interval(0.5, 1.0, curve: Curves.easeIn),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.center,
        children: [...previous, if (current != null) current],
      ),
      child: Text(
        text,
        key: ValueKey(text),
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }
}

// ─── Mode toggle ──────────────────────────────────────────────────────────────
class _ModeToggle extends StatelessWidget {
  final String mode;
  final void Function(String) onSwitch;
  const _ModeToggle({required this.mode, required this.onSwitch});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFF111113),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _border, width: 0.5),
      ),
      child: Row(children: [
        _Tab(label: 'Sign Up',  isActive: mode == 'signup', onTap: () => onSwitch('signup')),
        _Tab(label: 'Sign In',  isActive: mode == 'signin', onTap: () => onSwitch('signin')),
      ]),
    );
  }
}

class _Tab extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _Tab({required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: label,
        child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: isActive ? _surface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: isActive
                ? Border.all(color: _border.withValues(alpha: 0.8), width: 0.5)
                : null,
            boxShadow: isActive
                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 4, offset: const Offset(0, 1))]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
              color: isActive ? _text : _sub,
            ),
          ),
        ),
      ),
      ),
    );
  }
}

// ─── Role grid ────────────────────────────────────────────────────────────────
class _RoleGrid extends StatelessWidget {
  final String? selected;
  final void Function(String) onSelect;

  static const _roles = [
    ('landlord',   'Landlord',   Icons.home_outlined,    'I let out property'),
    ('tenant',     'Tenant',     Icons.person_outlined,  'I rent my home'),
    ('contractor', 'Contractor', Icons.build_outlined,   'I do the repairs'),
    ('agent',      'Agent',      Icons.business_outlined,'I manage for clients'),
  ];

  const _RoleGrid({this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 2.4,
      children: _roles
          .map((r) => _RoleCard(
                id:         r.$1,
                label:      r.$2,
                icon:       r.$3,
                subtitle:   r.$4,
                isSelected: selected == r.$1,
                onTap:      () => onSelect(r.$1),
              ))
          .toList(),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String id;
  final String label;
  final IconData icon;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.id,
    required this.label,
    required this.icon,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label — $subtitle',
      child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? _green.withValues(alpha: 0.1)
              : _surface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isSelected ? _green.withValues(alpha: 0.6) : _border,
            width: isSelected ? 1.5 : 0.5,
          ),
        ),
        child: Row(children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isSelected
                  ? _green.withValues(alpha: 0.15)
                  : _card,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon,
                size: 14,
                color: isSelected ? _green : _sub),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? _text : _text)),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 10,
                          color: isSelected ? _green.withValues(alpha: 0.8) : _muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ]),
          ),
        ]),
      ),
      ),
    );
  }
}

// ─── Footer switch ────────────────────────────────────────────────────────────
class _FooterSwitch extends StatelessWidget {
  final String mode;
  final void Function(String) onSwitch;
  const _FooterSwitch({required this.mode, required this.onSwitch});

  @override
  Widget build(BuildContext context) {
    final isSignUp = mode == 'signup';
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(
        isSignUp ? 'Already have an account? ' : "Don't have an account? ",
        style: const TextStyle(fontSize: 13, color: _sub),
      ),
      TextButton(
        onPressed: () => onSwitch(isSignUp ? 'signin' : 'signup'),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          isSignUp ? 'Sign in' : 'Sign up',
          style: const TextStyle(
              fontSize: 13, color: _green, fontWeight: FontWeight.w600),
        ),
      ),
    ]);
  }
}
