import 'package:flow_app/core/widgets/abode_toast.dart';
import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/contractor_link_providers.dart';

/// A landlord's own contractors — the trades they already work with.
///
/// Deliberately separate from Abode's central vetting. A landlord's plumber
/// does not need to be in the open pool to do their jobs; a centrally-vetted
/// contractor is not automatically on anyone's list.
class LandlordContractorsScreen extends ConsumerWidget {
  const LandlordContractorsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final async = ref.watch(myContractorsProvider);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: p.text, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('My contractors',
          style: TextStyle(color: p.text, fontSize: 18,
              fontWeight: FontWeight.w700, letterSpacing: -0.3)),
      ),
      body: RefreshIndicator(
        color: p.green,
        onRefresh: () async => ref.invalidate(myContractorsProvider),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          error: (_, __) => _Message(
            p: p,
            icon: Icons.error_outline_rounded,
            title: 'Could not load your contractors',
            body: 'Pull down to try again.'),
          data: (all) {
            if (all.isEmpty) {
              return ListView(children: [
                const SizedBox(height: 60),
                _EmptyState(p: p, onInvite: () => _invite(context, ref)),
              ]);
            }

            final active  = all.where((c) => c.isActive).toList();
            final pending = all.where((c) => c.isPending).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
              children: [
                _Intro(p: p),
                const SizedBox(height: 16),
                _InviteButton(p: p, onTap: () => _invite(context, ref)),
                const SizedBox(height: 24),

                if (active.isNotEmpty) ...[
                  _SectionLabel(p: p, label: 'On your list', count: active.length),
                  const SizedBox(height: 10),
                  ...active.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ContractorCard(
                      c: c, p: p,
                      onRemove: () => _remove(context, ref, c)),
                  )),
                  const SizedBox(height: 20),
                ],

                if (pending.isNotEmpty) ...[
                  _SectionLabel(p: p, label: 'Awaiting their confirmation',
                      count: pending.length),
                  const SizedBox(height: 6),
                  Text(
                    'A contractor has to accept before you can send them work.',
                    style: TextStyle(color: p.muted, fontSize: 12, height: 1.45)),
                  const SizedBox(height: 10),
                  ...pending.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ContractorCard(
                      c: c, p: p,
                      onRemove: () => _remove(context, ref, c)),
                  )),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _invite(BuildContext context, WidgetRef ref) async {
    await showAdaptiveSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _InviteSheet(),
    );
  }

  Future<void> _remove(
      BuildContext context, WidgetRef ref, LinkedContractor c) async {
    final p = AbodePalette.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        title: Text(c.isPending ? 'Cancel invitation?' : 'Remove contractor?',
          style: TextStyle(color: p.text, fontSize: 17, fontWeight: FontWeight.w700)),
        content: Text(
          c.isPending
              ? '${c.displayName} will no longer be able to join your list from '
                'this invitation.'
              : '${c.displayName} will no longer see your jobs. Work already '
                'assigned to them is unaffected.',
          style: TextStyle(color: p.sub, fontSize: 13.5, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Keep', style: TextStyle(color: p.muted))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(c.isPending ? 'Cancel invite' : 'Remove',
                style: TextStyle(color: p.red, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await ref.read(removeContractorLinkProvider.notifier).remove(c.linkId);
    if (!context.mounted) return;
    showAbodeToast(
      context,
      ok ? 'Removed ${c.displayName}' : 'Could not remove — try again',
      isError: !ok);
  }
}

// ─── Intro ────────────────────────────────────────────────────────────────────
class _Intro extends StatelessWidget {
  final AbodePalette p;
  const _Intro({required this.p});

  @override
  Widget build(BuildContext context) => Text(
    'The trades you already use. Invite them once, then send jobs straight to '
    'them instead of waiting for someone to pick the job up.',
    style: TextStyle(color: p.sub, fontSize: 13, height: 1.5));
}

// ─── Section label ────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final AbodePalette p;
  final String label;
  final int count;
  const _SectionLabel({required this.p, required this.label, required this.count});

  @override
  Widget build(BuildContext context) => Row(children: [
    Text(label.toUpperCase(),
      style: TextStyle(color: p.muted, fontSize: 10.5,
          fontWeight: FontWeight.w700, letterSpacing: 0.7)),
    const SizedBox(width: 7),
    Text('$count',
      style: TextStyle(color: p.muted, fontSize: 10.5, fontWeight: FontWeight.w700)),
  ]);
}

// ─── Contractor card ──────────────────────────────────────────────────────────
class _ContractorCard extends StatelessWidget {
  final LinkedContractor c;
  final AbodePalette p;
  final VoidCallback onRemove;

  const _ContractorCard({required this.c, required this.p, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
        boxShadow: p.cardShadow,
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: p.green.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(11)),
          child: Center(
            child: Text(c.displayName.characters.first.toUpperCase(),
              style: TextStyle(color: p.green, fontSize: 16,
                  fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(width: 12),

        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.displayName,
              style: TextStyle(color: p.text, fontSize: 14.5,
                  fontWeight: FontWeight.w600),
              maxLines: 1, overflow: TextOverflow.ellipsis),

            if (c.email != null && c.email != c.displayName) ...[
              const SizedBox(height: 2),
              Text(c.email!,
                style: TextStyle(color: p.muted, fontSize: 11.5),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            ],

            if (c.workTypes.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(c.workTypes.join(' · '),
                style: TextStyle(color: p.sub, fontSize: 12),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            ],

            const SizedBox(height: 7),
            Wrap(spacing: 6, runSpacing: 5, children: [
              if (c.isPending)
                _Chip(
                  label: c.hasSignedUp ? 'Invited' : 'Invite sent',
                  color: p.amber, p: p)
              else if (c.totalRatings > 0)
                _Chip(
                  label: '${c.averageRating.toStringAsFixed(1)} ★ '
                         '(${c.totalRatings})',
                  color: p.green, p: p),
              // Central vetting is a separate fact, not a requirement to work
              // for this landlord. Only shown when it is actually true.
              if (c.isCentrallyVetted)
                _Chip(label: 'Abode verified', color: p.green, p: p),
            ]),

            if (c.isPending) ...[
              const SizedBox(height: 6),
              Text('Invited ${DateFormat('d MMM').format(c.invitedAt)}',
                style: TextStyle(color: p.muted, fontSize: 11)),
            ],
          ]),
        ),

        IconButton(
          icon: Icon(Icons.more_horiz_rounded, color: p.muted, size: 19),
          onPressed: onRemove,
          tooltip: c.isPending ? 'Cancel invitation' : 'Remove',
        ),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  final AbodePalette p;
  const _Chip({required this.label, required this.color, required this.p});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: color.withValues(alpha: 0.22)),
    ),
    child: Text(label,
      style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w700)),
  );
}

// ─── Invite button ────────────────────────────────────────────────────────────
class _InviteButton extends StatelessWidget {
  final AbodePalette p;
  final VoidCallback onTap;
  const _InviteButton({required this.p, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        color: p.green, borderRadius: BorderRadius.circular(13)),
      child: const Center(
        child: Text('Invite a contractor',
          style: TextStyle(color: Colors.white, fontSize: 14.5,
              fontWeight: FontWeight.w700)),
      ),
    ),
  );
}

// ─── Empty state ──────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final AbodePalette p;
  final VoidCallback onInvite;
  const _EmptyState({required this.p, required this.onInvite});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 32),
    child: Column(children: [
      Container(
        width: 72, height: 72,
        decoration: BoxDecoration(
          color: p.green.withValues(alpha: 0.1), shape: BoxShape.circle),
        child: Icon(Icons.handyman_outlined, color: p.green, size: 32)),
      const SizedBox(height: 20),
      Text('No contractors yet',
        style: TextStyle(color: p.text, fontSize: 17, fontWeight: FontWeight.w700)),
      const SizedBox(height: 9),
      Text(
        'Invite the trades you already trust — your plumber, your electrician, '
        'your handyman. Once they accept, you can send jobs straight to them.',
        style: TextStyle(color: p.muted, fontSize: 13, height: 1.55),
        textAlign: TextAlign.center),
      const SizedBox(height: 24),
      GestureDetector(
        onTap: onInvite,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
          decoration: BoxDecoration(
            color: p.green, borderRadius: BorderRadius.circular(14)),
          child: const Text('Invite a contractor',
            style: TextStyle(color: Colors.white, fontSize: 15,
                fontWeight: FontWeight.w700)),
        ),
      ),
    ]),
  );
}

class _Message extends StatelessWidget {
  final AbodePalette p;
  final IconData icon;
  final String title;
  final String body;
  const _Message({required this.p, required this.icon,
      required this.title, required this.body});

  @override
  Widget build(BuildContext context) => ListView(children: [
    const SizedBox(height: 80),
    Icon(icon, color: p.muted, size: 34),
    const SizedBox(height: 14),
    Center(child: Text(title,
      style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w700))),
    const SizedBox(height: 6),
    Center(child: Text(body, style: TextStyle(color: p.muted, fontSize: 13))),
  ]);
}

// ─── Invite sheet ─────────────────────────────────────────────────────────────
class _InviteSheet extends ConsumerStatefulWidget {
  const _InviteSheet();
  @override
  ConsumerState<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends ConsumerState<_InviteSheet> {
  final _ctrl = TextEditingController();
  bool _sending = false;

  bool get _canSend => !_sending &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_ctrl.text.trim());

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text('Invite a contractor',
                    style: TextStyle(color: p.text, fontSize: 18,
                        fontWeight: FontWeight.w700)),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Icon(Icons.close_rounded, color: p.muted, size: 20)),
              ]),
              const SizedBox(height: 6),
              Text(
                'They get an email invitation. Once they accept, you can assign '
                'them jobs directly.',
                style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.5)),
              const SizedBox(height: 18),

              TextField(
                controller: _ctrl,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                onChanged: (_) => setState(() {}),
                style: TextStyle(color: p.text, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'their@email.co.uk',
                  hintStyle: TextStyle(color: p.muted, fontSize: 13),
                  filled: true,
                  fillColor: p.card,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.border)),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.border)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.green)),
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: _canSend ? _send : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    decoration: BoxDecoration(
                      color: _canSend ? p.green : p.border,
                      borderRadius: BorderRadius.circular(14)),
                    child: Center(
                      child: _sending
                          ? const SizedBox(width: 20, height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                          : Text('Send invitation',
                              style: TextStyle(
                                color: _canSend ? Colors.white : p.muted,
                                fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    final message =
        await ref.read(inviteContractorProvider.notifier).invite(_ctrl.text);
    if (!mounted) return;
    if (message != null) {
      Navigator.of(context).pop();
      showAbodeToast(context, message);
    } else {
      setState(() => _sending = false);
      showAbodeToast(context, 'Could not send the invitation — try again',
          isError: true);
    }
  }
}
