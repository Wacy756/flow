import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../models/tenancy.dart';
import '../providers/dashboard_providers.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

// ─── Entry point ──────────────────────────────────────────────────────────────

/// Call this from a tenancy card (mid-tenancy) or from an empty property.
/// Pass [tenancy] to link a tenant to an existing tenancy.
void showInviteTenantSheet(BuildContext context, {required Tenancy tenancy}) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _InviteTenantSheet(tenancy: tenancy),
  );
}

// ─── Shell ────────────────────────────────────────────────────────────────────

class _InviteTenantSheet extends ConsumerStatefulWidget {
  final Tenancy tenancy;
  const _InviteTenantSheet({required this.tenancy});
  @override
  ConsumerState<_InviteTenantSheet> createState() => _InviteTenantSheetState();
}

class _InviteTenantSheetState extends ConsumerState<_InviteTenantSheet> {
  // 0 = choose path, 1 = invite new, 2 = link existing
  int _mode = 0;

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: switch (_mode) {
            1 => _InviteNewForm(tenancy: widget.tenancy,
                onBack: () => setState(() => _mode = 0)),
            2 => _LinkExistingForm(tenancy: widget.tenancy,
                onBack: () => setState(() => _mode = 0)),
            _ => _ChooseMode(
                tenancy: widget.tenancy,
                onInviteNew: () => setState(() => _mode = 1),
                onLinkExisting: () => setState(() => _mode = 2),
              ),
          },
        ),
      ),
    );
  }
}

// ─── Mode 0: choose ───────────────────────────────────────────────────────────

class _ChooseMode extends StatelessWidget {
  final Tenancy tenancy;
  final VoidCallback onInviteNew;
  final VoidCallback onLinkExisting;
  const _ChooseMode({required this.tenancy, required this.onInviteNew, required this.onLinkExisting});

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);

    final hasTenant = tenancy.tenant?.fullName != null || tenancy.invitedEmail != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Header
        Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: p.blue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.person_add_outlined, color: p.blue, size: 20)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(hasTenant ? 'Manage Tenant' : 'Add a Tenant',
              style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w800)),
            Text(tenancy.shortAddress, style: TextStyle(color: p.muted, fontSize: 12),
              overflow: TextOverflow.ellipsis),
          ])),
        ]),

        // Show pending invite if exists
        if (tenancy.invitedEmail != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.amber.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.amber.withValues(alpha: 0.25))),
            child: Row(children: [
              Icon(Icons.schedule_rounded, size: 14, color: p.amber),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Invite pending', style: TextStyle(color: p.amber, fontSize: 12, fontWeight: FontWeight.w600)),
                Text(tenancy.invitedEmail!, style: TextStyle(color: p.sub, fontSize: 11)),
              ])),
            ]),
          ),
        ],

        const SizedBox(height: 20),

        _PathTile(
          icon: Icons.mark_email_unread_outlined,
          color: p.blue,
          title: 'Invite new tenant',
          sub: 'Send an invite to someone not yet on Abode. They\'ll get a magic link to create their account and get auto-linked to this tenancy.',
          onTap: onInviteNew,
          p: p,
        ),
        const SizedBox(height: 10),
        _PathTile(
          icon: Icons.person_search_outlined,
          color: p.green,
          title: 'Link existing Abode user',
          sub: 'Your tenant already has an Abode account — mid-tenancy or joining an existing tenancy. Search by email to link them instantly.',
          onTap: onLinkExisting,
          p: p,
        ),
      ]),
    );
  }
}

// ─── Mode 1: invite new ───────────────────────────────────────────────────────

class _InviteNewForm extends ConsumerStatefulWidget {
  final Tenancy tenancy;
  final VoidCallback onBack;
  const _InviteNewForm({required this.tenancy, required this.onBack});
  @override ConsumerState<_InviteNewForm> createState() => _InviteNewFormState();
}

class _InviteNewFormState extends ConsumerState<_InviteNewForm> {
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  @override void dispose() { _nameCtrl.dispose(); _emailCtrl.dispose(); super.dispose(); }

  bool get _canSend => _emailCtrl.text.trim().isNotEmpty && _nameCtrl.text.trim().isNotEmpty && !_saving;

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _BackHandle(onBack: widget.onBack, p: p),
        const SizedBox(height: 20),
        Text('Invite new tenant', style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(widget.tenancy.shortAddress, style: TextStyle(color: p.muted, fontSize: 12)),
        const SizedBox(height: 16),

        // Info
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.blue.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.blue.withValues(alpha: 0.2))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline_rounded, size: 14, color: p.blue),
            const SizedBox(width: 8),
            Expanded(child: Text(
              'The tenant\'s email is stored on their tenancy. When they sign up to Abode with this email, they\'ll be automatically linked to this tenancy.',
              style: TextStyle(color: p.blue, fontSize: 12, height: 1.4))),
          ]),
        ),
        const SizedBox(height: 20),

        _Label('Full name', p),
        const SizedBox(height: 6),
        _Field(ctrl: _nameCtrl, hint: 'e.g. Laura Johnson', p: p,
          type: TextInputType.name, caps: TextCapitalization.words),
        const SizedBox(height: 12),
        _Label('Email address', p),
        const SizedBox(height: 6),
        _Field(ctrl: _emailCtrl, hint: 'tenant@email.com', p: p,
          type: TextInputType.emailAddress, onChanged: (_) => setState(() => _error = null)),
        const SizedBox(height: 4),
        Text('An invitation email will be sent to this address.',
          style: TextStyle(color: p.muted, fontSize: 11)),

        if (_error != null) ...[
          const SizedBox(height: 10),
          _ErrorBanner(_error!, p: p),
        ],
        const SizedBox(height: 24),

        _PrimaryBtn(
          label: 'Save & invite',
          enabled: _canSend,
          loading: _saving,
          color: p.blue,
          onTap: _save,
        ),
      ]),
    );
  }

  Future<void> _save() async {
    if (!_canSend) return;
    setState(() { _saving = true; _error = null; });
    try {
      final email = _emailCtrl.text.trim().toLowerCase();
      final name  = _nameCtrl.text.trim();

      // Check if this email already has an Abode account
      final existing = await supabase.from('profiles')
          .select('id').eq('email', email).maybeSingle();

      if (existing != null) {
        // They exist — link directly, no invite email needed
        await supabase.from('tenancies').update({
          'tenant_id': existing['id'],
          'invited_email': null,
        }).eq('id', widget.tenancy.id);
      } else {
        // No account yet — store invited_email so they get auto-linked on signup
        await supabase.from('tenancies').update({
          'invited_email': email,
        }).eq('id', widget.tenancy.id);

        // Send invitation email via Resend
        final landlordProfile = await supabase.from('profiles')
            .select('full_name').eq('id', supabase.auth.currentUser!.id).maybeSingle();
        final landlordName = (landlordProfile?['full_name'] as String?)
            ?? supabase.auth.currentUser!.email
            ?? 'Your landlord';

        await supabase.functions.invoke('send-invitation-email', body: {
          'tenant_email': email,
          'landlord_name': landlordName,
          'property_address': widget.tenancy.shortAddress,
        });
      }

      ref.invalidate(landlordTenanciesProvider);

      if (mounted) {
        Navigator.pop(context);
        showAbodeToast(context, existing != null
              ? '$name linked to this tenancy'
              : 'Invite sent to $email');
      }
    } catch (e) {
      setState(() { _saving = false; _error = 'Failed to save — please try again.'; });
    }
  }
}

// ─── Mode 2: link existing ────────────────────────────────────────────────────

class _LinkExistingForm extends ConsumerStatefulWidget {
  final Tenancy tenancy;
  final VoidCallback onBack;
  const _LinkExistingForm({required this.tenancy, required this.onBack});
  @override ConsumerState<_LinkExistingForm> createState() => _LinkExistingFormState();
}

class _LinkExistingFormState extends ConsumerState<_LinkExistingForm> {
  final _emailCtrl = TextEditingController();
  Map<String, dynamic>? _found;
  bool _searching = false;
  bool _linking   = false;
  String? _error;

  @override void dispose() { _emailCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _BackHandle(onBack: widget.onBack, p: p),
        const SizedBox(height: 20),
        Text('Link existing tenant', style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(widget.tenancy.shortAddress, style: TextStyle(color: p.muted, fontSize: 12)),
        const SizedBox(height: 20),

        _Label('Tenant\'s Abode email', p),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: _Field(
            ctrl: _emailCtrl,
            hint: 'tenant@email.com',
            p: p,
            type: TextInputType.emailAddress,
            onChanged: (_) => setState(() { _found = null; _error = null; }),
          )),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _searching ? null : _search,
            child: Container(
              width: 48, height: 48,
              decoration: BoxDecoration(color: p.green, borderRadius: BorderRadius.circular(12)),
              child: _searching
                  ? const Padding(padding: EdgeInsets.all(14),
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.search_rounded, color: Colors.white, size: 22)),
          ),
        ]),

        if (_error != null) ...[const SizedBox(height: 10), _ErrorBanner(_error!, p: p)],

        if (_found != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.green.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.green.withValues(alpha: 0.3))),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: p.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10)),
                child: Center(child: Text(
                  (_found!['full_name'] as String? ?? '?').split(' ')
                      .map((w) => w.isNotEmpty ? w[0] : '').take(2).join().toUpperCase(),
                  style: TextStyle(color: p.green, fontWeight: FontWeight.w700)))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_found!['full_name'] as String? ?? 'Unknown',
                  style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w600)),
                Text(_found!['email'] as String? ?? '',
                  style: TextStyle(color: p.sub, fontSize: 12)),
              ])),
              Icon(Icons.check_circle_rounded, color: p.green, size: 20),
            ]),
          ),
          const SizedBox(height: 20),
          _PrimaryBtn(
            label: 'Link tenant',
            enabled: !_linking,
            loading: _linking,
            color: p.green,
            onTap: _link,
          ),
        ],
      ]),
    );
  }

  Future<void> _search() async {
    final email = _emailCtrl.text.trim().toLowerCase();
    if (email.isEmpty) return;
    setState(() { _searching = true; _error = null; _found = null; });
    try {
      final result = await supabase.from('profiles')
          .select('id, full_name, email, role')
          .eq('email', email)
          .maybeSingle();
      if (result == null) {
        setState(() => _error = 'No Abode account found for that email. Use "Invite new tenant" instead.');
      } else {
        setState(() => _found = result);
      }
    } catch (_) {
      setState(() => _error = 'Search failed — please try again.');
    } finally {
      setState(() => _searching = false);
    }
  }

  Future<void> _link() async {
    if (_found == null) return;
    setState(() => _linking = true);
    try {
      await supabase.from('tenancies').update({
        'tenant_id': _found!['id'],
        'invited_email': null,
        'status': 'active',
      }).eq('id', widget.tenancy.id);

      ref.invalidate(landlordTenanciesProvider);

      if (mounted) {
        Navigator.pop(context);
        showAbodeToast(context, '${_found!['full_name']} linked to ${widget.tenancy.shortAddress}');
      }
    } catch (_) {
      setState(() { _linking = false; _error = 'Failed — please try again.'; });
    }
  }
}

// ─── Shared widgets ───────────────────────────────────────────────────────────

class _PathTile extends StatelessWidget {
  final IconData icon; final Color color; final String title, sub;
  final VoidCallback onTap; final AbodePalette p;
  const _PathTile({required this.icon, required this.color, required this.title,
      required this.sub, required this.onTap, required this.p});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border), boxShadow: p.cardShadow),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(sub, style: TextStyle(color: p.sub, fontSize: 12, height: 1.4)),
        ])),
        const SizedBox(width: 8),
        Icon(Icons.arrow_forward_ios_rounded, size: 14, color: p.muted),
      ]),
    ),
  );
}

class _BackHandle extends StatelessWidget {
  final VoidCallback onBack; final AbodePalette p;
  const _BackHandle({required this.onBack, required this.p});
  @override
  Widget build(BuildContext context) => Row(children: [
    GestureDetector(onTap: onBack,
      child: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: p.sub)),
    const SizedBox(width: 12),
  ]);
}

class _Label extends StatelessWidget {
  final String text; final AbodePalette p;
  const _Label(this.text, this.p);
  @override
  Widget build(BuildContext context) => Text(text,
    style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3));
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl; final String hint; final AbodePalette p;
  final TextInputType? type; final TextCapitalization caps;
  final ValueChanged<String>? onChanged;
  const _Field({required this.ctrl, required this.hint, required this.p,
      this.type, this.caps = TextCapitalization.none, this.onChanged});
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl, keyboardType: type, textCapitalization: caps,
    onChanged: onChanged,
    style: TextStyle(color: p.text, fontSize: 15),
    decoration: InputDecoration(
      hintText: hint, hintStyle: TextStyle(color: p.muted, fontSize: 15),
      filled: true, fillColor: p.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: p.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: p.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: p.green, width: 1.5)),
    ),
  );
}

class _PrimaryBtn extends StatelessWidget {
  final String label; final bool enabled, loading; final Color color; final VoidCallback onTap;
  const _PrimaryBtn({required this.label, required this.enabled, required this.loading,
      required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: enabled ? color : AbodePalette.of(context).border,
          borderRadius: BorderRadius.circular(14)),
        child: Center(child: loading
            ? const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Text(label, style: TextStyle(
                color: enabled ? Colors.white : AbodePalette.of(context).muted,
                fontSize: 15, fontWeight: FontWeight.w700))),
      ),
    ),
  );
}

class _ErrorBanner extends StatelessWidget {
  final String message; final AbodePalette p;
  const _ErrorBanner(this.message, {required this.p});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: p.red.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: p.red.withValues(alpha: 0.2))),
    child: Row(children: [
      Icon(Icons.error_outline_rounded, size: 14, color: p.red),
      const SizedBox(width: 8),
      Expanded(child: Text(message, style: TextStyle(color: p.red, fontSize: 12))),
    ]),
  );
}
