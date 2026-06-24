import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../models/contractor_profile.dart';
import '../providers/dashboard_providers.dart';
import 'contractor_onboarding_screen.dart';

class ContractorRejectedScreen extends ConsumerStatefulWidget {
  final UserProfile profile;
  final ContractorDetails cp;
  const ContractorRejectedScreen({
    super.key,
    required this.profile,
    required this.cp,
  });

  @override
  ConsumerState<ContractorRejectedScreen> createState() =>
      _ContractorRejectedScreenState();
}

class _ContractorRejectedScreenState
    extends ConsumerState<ContractorRejectedScreen> {
  bool _reapplying = false;

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);

    if (_reapplying) {
      return ContractorOnboardingScreen(
        onComplete: () => ref.invalidate(contractorProfileProvider),
      );
    }

    final reason = widget.cp.rejectionReason?.isNotEmpty == true
        ? widget.cp.rejectionReason!
        : 'Your application did not meet our current requirements.';

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 32),

            // ── Icon ──────────────────────────────────────────────────────────
            Center(
              child: Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: p.red.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: p.red.withValues(alpha: 0.3), width: 2),
                ),
                child: Icon(Icons.cancel_outlined, color: p.red, size: 36),
              ),
            ),
            const SizedBox(height: 20),

            // ── Heading ───────────────────────────────────────────────────────
            Text(
              'Application Not Approved',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.text,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Unfortunately your application was not approved at this time.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.sub, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 28),

            // ── Reason card ───────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.red.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.red.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.info_outline, color: p.red, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'Reason for rejection',
                      style: TextStyle(
                        color: p.red,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Text(
                    reason,
                    style: TextStyle(color: p.text, fontSize: 14, height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── What you can do ───────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What you can do',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.upload_file_outlined,
                    text: 'Upload updated or corrected documents',
                    p: p,
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.verified_outlined,
                    text: 'Ensure all certifications are current and valid',
                    p: p,
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.send_outlined,
                    text: 'Re-submit for review — we\'ll assess your updated application',
                    p: p,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ── Re-apply CTA ──────────────────────────────────────────────────
            _ReapplyButton(
              onPressed: () async {
                final notifier = ref.read(resetForReapplyProvider.notifier);
                final ok = await notifier.reset();
                if (ok && mounted) {
                  setState(() => _reapplying = true);
                }
              },
            ),
            const SizedBox(height: 12),

            // ── Contact support ────────────────────────────────────────────────
            OutlinedButton.icon(
              onPressed: () async {
                final uri = Uri.parse(
                  'mailto:hello@useabode.co.uk?subject=Application%20Review%20Query');
                if (await canLaunchUrl(uri)) launchUrl(uri);
              },
              icon: Icon(Icons.mail_outline_rounded, size: 16, color: p.sub),
              label: Text('Contact support',
                  style: TextStyle(color: p.sub)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: p.border),
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),

            // ── Sign out ──────────────────────────────────────────────────────
            OutlinedButton.icon(
              onPressed: () async => supabase.auth.signOut(),
              icon: Icon(Icons.logout_outlined, size: 16, color: p.muted),
              label: Text('Sign out',
                  style: TextStyle(color: p.muted)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: p.muted.withValues(alpha: 0.4)),
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ─── Re-apply button with loading state ───────────────────────────────────────
class _ReapplyButton extends ConsumerWidget {
  final VoidCallback onPressed;
  const _ReapplyButton({required this.onPressed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AbodePalette.of(context);
    final state = ref.watch(resetForReapplyProvider);
    return ElevatedButton.icon(
      onPressed: state.isLoading ? null : onPressed,
      icon: state.isLoading
          ? const SizedBox(
              width: 16, height: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white),
            )
          : const Icon(Icons.refresh_rounded, size: 18, color: Colors.white),
      label: Text(
        state.isLoading ? 'Resetting...' : 'Re-apply Now',
        style: const TextStyle(
            color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: p.orange,
        minimumSize: const Size(double.infinity, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final AbodePalette p;
  const _InfoRow({required this.icon, required this.text, required this.p});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: p.sub, size: 15),
      const SizedBox(width: 8),
      Expanded(
        child: Text(text,
            style: TextStyle(color: p.sub, fontSize: 13, height: 1.4)),
      ),
    ],
  );
}
