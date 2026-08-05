import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/payment_state.dart';

void showContractorTosSheet(BuildContext context) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _TosSheet(),
  );
}

class _TosSheet extends StatelessWidget {
  const _TosSheet();

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 0.96,
      minChildSize: 0.5,
      builder: (_, sc) => Container(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(children: [
          // Handle + header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(children: [
              Row(children: [
                Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: p.amber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.gavel_outlined, color: p.amber, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Contractor Terms of Service',
                    style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w700)),
                  Text('Abode · Last updated June 2026',
                    style: TextStyle(color: p.muted, fontSize: 11)),
                ])),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Icon(Icons.close, color: p.muted, size: 20),
                ),
              ]),
              const SizedBox(height: 14),
              Container(height: 1, color: p.border),
            ]),
          ),

          // Body
          Expanded(child: ListView(
            controller: sc,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
            children: [
              _intro(p),
              _section(p, '1. Definitions',
                '1.1 "Abode" means Abode Technologies Ltd, a company registered in England and Wales.\n\n'
                '1.2 "Platform" means the Abode mobile application and associated services.\n\n'
                '1.3 "Contractor" means any individual or business that registers on the Platform to offer trade or maintenance services.\n\n'
                '1.4 "Landlord" means a property owner or manager who instructs work through the Platform.\n\n'
                '1.5 "Job" means a maintenance or repair task assigned to a Contractor via the Platform.'),

              _section(p, '2. Platform Role & Liability',
                '2.1 Abode is a technology intermediary only. We connect Landlords with Contractors. We are not a party to any contract for works between a Landlord and a Contractor.\n\n'
                '2.2 Abode makes no warranty, representation or guarantee regarding the quality, fitness for purpose, or outcome of any work carried out by a Contractor.\n\n'
                '2.3 Abode shall not be liable for any loss, damage, injury, or cost arising from:\n'
                '   (a) defective or incomplete workmanship;\n'
                '   (b) damage to property caused during works;\n'
                '   (c) personal injury to any person;\n'
                '   (d) any dispute between a Contractor and a Landlord;\n'
                '   (e) any regulatory or compliance failure by a Contractor.\n\n'
                '2.4 The Contractor bears sole responsibility for the quality and legality of all work performed. This responsibility cannot be transferred to Abode.\n\n'
                '2.5 Nothing in these terms excludes liability for death or personal injury caused by negligence, fraud, or any other liability that cannot be excluded by law.'),

              _section(p, '3. Contractor Obligations',
                '3.1 You must hold valid public liability insurance of at least £1,000,000 and provide evidence on request.\n\n'
                '3.2 You must hold all trade-specific certifications required by UK law for the work you undertake (e.g. Gas Safe registration, NICEIC registration).\n\n'
                '3.3 You must carry out all work to a professional standard, in compliance with applicable UK building regulations, health and safety legislation, and relevant British Standards.\n\n'
                '3.4 You must not misrepresent your qualifications, experience, or insurance status on the Platform.\n\n'
                '3.5 You must not use the Platform to solicit work directly from Landlords outside of the Platform in order to avoid the platform fee once it applies.\n\n'
                '3.6 You must keep all personal data of Landlords and Tenants confidential and comply with the UK GDPR and Data Protection Act 2018.'),

              _section(p, '4. Job Completion & Evidence',
                '4.1 Before marking any Job as complete, you must submit a written work summary and at least one photograph of the completed work via the Platform.\n\n'
                '4.2 Submission of a work report does not constitute completion. The Job is only marked complete once the Landlord has reviewed and approved your report.\n\n'
                '4.3 Photographs and documentation submitted become part of the Job record and may be used in the event of a dispute.\n\n'
                '4.4 Knowingly submitting false, misleading, or fabricated evidence of completed work constitutes grounds for immediate account suspension and may constitute fraud under the Fraud Act 2006.'),

              _section(p, '5. Platform Fee & Payment',
                '${kPlatformFeeLive ? '5.1 Abode charges a platform fee of ${(PlatformFee.rate * 100).round()}% of the agreed job value, reflected in the net amount shown against each Job.' : '5.1 Abode\'s agreed platform fee is ${(PlatformFee.rate * 100).round()}% of the agreed job value, but it is not currently charged. During the current beta Abode collects no fee: the Landlord pays you the agreed amount in full, and no deduction is made from the amount shown against any Job. This clause will apply once fee collection goes live.'}\n\n'
                '5.2 Abode does not hold client money, is not a payment institution, and does not transfer funds. Payment is made to you directly by the Landlord, by whatever method you agree with them.\n\n'
                '5.3 The Landlord approving a Job marks it "Approved for payment" — a record that the amount has been agreed, not that it has been sent. It is marked "Paid" only once the Landlord confirms they have paid you, together with the method and date. Abode records these statements; it does not verify that funds were received.\n\n'
                '5.4 If you have not been paid, your claim is against the Landlord. Abode is not liable for a Landlord\'s failure to pay and does not guarantee payment.\n\n'
                '5.5 In the event of a dispute, payment may be withheld until the dispute is resolved. Abode may facilitate dispute resolution but will not act as arbitrator.\n\n'
                '5.6 You are solely responsible for declaring all income earned through work found on the Platform to HMRC and paying any applicable income tax, National Insurance, and VAT.'),

              _section(p, '6. Disputes',
                '6.1 If a Landlord disputes your work, the Job will enter a "Disputed" state and will not be approved for payment until it is resolved.\n\n'
                '6.2 You will be notified of the dispute reason and given the opportunity to respond.\n\n'
                '6.3 Abode may, at its sole discretion, facilitate communication between parties but will not adjudicate the dispute or make any findings of fact.\n\n'
                '6.4 Persistent disputes or evidence of poor workmanship may result in suspension or permanent removal from the Platform.\n\n'
                '6.5 Nothing in this clause prevents either party from pursuing remedies through the courts or alternative dispute resolution.'),

              _section(p, '7. Account & Conduct',
                '7.1 You must be at least 18 years of age and legally permitted to work in the United Kingdom.\n\n'
                '7.2 Your account is personal to you. You must not share login credentials or allow another person to operate your account.\n\n'
                '7.3 Abode may suspend or terminate your account at any time if you breach these Terms, provide false information, or behave in a manner that brings Abode into disrepute.\n\n'
                '7.4 Upon termination, any outstanding approved payouts will be released. Disputed or withheld payments will be resolved in accordance with Clause 6.'),

              _section(p, '8. Data & Privacy',
                '8.1 By using the Platform, you consent to Abode processing your personal data as described in our Privacy Policy.\n\n'
                '8.2 Your name, trade type, service area, and aggregated rating may be visible to Landlords on the Platform.\n\n'
                '8.3 Job evidence (photos, reports) is stored securely and accessible only to you, the relevant Landlord, and Abode staff for dispute or audit purposes.\n\n'
                '8.4 We will not sell your personal data to third parties.'),

              _section(p, '9. Governing Law',
                '9.1 These Terms are governed by the laws of England and Wales.\n\n'
                '9.2 Any dispute arising from these Terms shall be subject to the exclusive jurisdiction of the courts of England and Wales.\n\n'
                '9.3 Abode reserves the right to amend these Terms at any time. You will be notified of material changes and continued use of the Platform constitutes acceptance.'),

              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.amber.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.amber.withValues(alpha: 0.2)),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.info_outline, color: p.amber, size: 15),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    'These terms were last reviewed in June 2026. Abode recommends that independent contractors seek independent legal advice before accepting work through the Platform.',
                    style: TextStyle(color: p.amber, fontSize: 12, height: 1.4),
                  )),
                ]),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.amber,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: const Text('Close', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ),
            ],
          )),
        ]),
      ),
    );
  }

  Widget _intro(AbodePalette p) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Text(
      'These Contractor Terms of Service ("Terms") govern your use of the Abode platform as a contractor. '
      'By accepting these Terms, you confirm that you have read, understood, and agree to be bound by them. '
      'Please read them carefully before proceeding.',
      style: TextStyle(color: p.sub, fontSize: 13, height: 1.6),
    ),
  );

  Widget _section(AbodePalette p, String title, String body) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title,
        style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
      const SizedBox(height: 8),
      Text(body,
        style: TextStyle(color: p.sub, fontSize: 13, height: 1.65)),
    ]),
  );
}
