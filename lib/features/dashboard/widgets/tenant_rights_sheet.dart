import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';

// ─── Entry point ──────────────────────────────────────────────────────────────
void showTenantRightsSheet(BuildContext context) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 0.97,
      minChildSize: 0.5,
      builder: (_, sc) => _TenantRightsSheet(scrollController: sc),
    ),
  );
}

// ─── Palette ──────────────────────────────────────────────────────────────────

const _teal    = Color(0xFF14B8A6);
const _green   = Color(0xFF22C55E);
const _amber   = Color(0xFFFBBF24);
const _red     = Color(0xFFEF4444);
const _blue    = Color(0xFF3B82F6);

enum _RightsTab { repairs, deposits, eviction, privacy, standards }

// ─── Sheet ────────────────────────────────────────────────────────────────────
class _TenantRightsSheet extends StatefulWidget {
  final ScrollController scrollController;
  const _TenantRightsSheet({required this.scrollController});

  @override
  State<_TenantRightsSheet> createState() => _TenantRightsSheetState();
}

class _TenantRightsSheetState extends State<_TenantRightsSheet> {
  AbodePalette get p => AbodePalette.of(context);

  _RightsTab _tab = _RightsTab.repairs;

  static const _tabs = [
    (_RightsTab.repairs,   'Repairs',    Icons.build_outlined),
    (_RightsTab.deposits,  'Deposits',   Icons.account_balance_outlined),
    (_RightsTab.eviction,  'Eviction',   Icons.gavel_outlined),
    (_RightsTab.privacy,   'Privacy',    Icons.visibility_off_outlined),
    (_RightsTab.standards, 'Standards',  Icons.verified_user_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);    return Container(
      decoration:  BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          _buildHeader(),
          _buildTabBar(),
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: _teal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child:
                    const Icon(Icons.balance_outlined, color: _teal, size: 20),
              ),
              const SizedBox(width: 12),
               Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Know Your Rights',
                        style: TextStyle(
                            color: p.text,
                            fontSize: 17,
                            fontWeight: FontWeight.w700)),
                    Text('UK tenant rights quick reference',
                        style: TextStyle(color: p.sub, fontSize: 12)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Icon(Icons.close, color: p.muted, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: _tabs.map((t) {
          final (tab, label, icon) = t;
          final active = tab == _tab;
          return GestureDetector(
            onTap: () => setState(() => _tab = tab),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: active
                    ? _teal.withValues(alpha: 0.15)
                    : p.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: active
                        ? _teal.withValues(alpha: 0.4)
                        : p.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon,
                      size: 13,
                      color: active ? _teal : p.sub),
                  const SizedBox(width: 5),
                  Text(label,
                      style: TextStyle(
                          color: active ? _teal : p.sub,
                          fontSize: 13,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.w400)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildContent() {
    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      children: [
        ...switch (_tab) {
          _RightsTab.repairs   => _buildRepairs(),
          _RightsTab.deposits  => _buildDeposits(),
          _RightsTab.eviction  => _buildEviction(),
          _RightsTab.privacy   => _buildPrivacy(),
          _RightsTab.standards => _buildStandards(),
        },
        // Legal guidance with no sources and no review date is not
        // trustworthy — especially while the law here is changing.
        const SizedBox(height: 20),
        const _SourcesFooter(),
      ],
    );
  }

  // ── Repairs ─────────────────────────────────────────────────────────────────
  List<Widget> _buildRepairs() => [
    _RightCard(
      icon: Icons.home_repair_service_outlined,
      color: _teal,
      title: 'Landlord Must Repair',
      items: [
        'Structure and exterior (roof, walls, windows, doors)',
        'Installations for water, gas, electricity, sanitation',
        'Space and water heating — boilers and radiators',
        'Common areas in shared buildings (hallways, lifts)',
        'Damp and mould caused by a structural fault',
      ],
    ),
    const SizedBox(height: 12),
    _RightCard(
      icon: Icons.person_outline,
      color: _green,
      title: 'Your Responsibilities',
      items: [
        'Minor repairs like changing lightbulbs, fuses, batteries',
        'Keeping the property clean and ventilated',
        'Reporting repairs to landlord promptly in writing',
        'Not causing deliberate damage',
        'Replacing items lost through fair wear and tear is NOT your responsibility',
      ],
    ),
    const SizedBox(height: 12),
    _RightCard(
      icon: Icons.timer_outlined,
      color: _amber,
      title: 'Response Timelines',
      items: [
        'Emergency (gas leak, flood, no heat in winter): 24 hours',
        'Urgent (broken boiler, severe damp): within 3–7 days',
        'Routine repairs: within 28 days is generally reasonable',
        "Awaab's Law applies to social housing (since Oct 2025). The government is consulting on extending it to private rentals. Private landlords must still keep homes free of serious hazards.",
      ],
    ),
    const SizedBox(height: 12),
    _InfoBox(
      text:
          "If your landlord fails to carry out repairs, you can report to your local council's Environmental Health department. They can serve a legal notice to force repairs. You should always report issues in writing (email or app) to create a paper trail.",
    ),
  ];

  // ── Deposits ────────────────────────────────────────────────────────────────
  List<Widget> _buildDeposits() => [
    _RightCard(
      icon: Icons.account_balance_outlined,
      color: _blue,
      title: 'Deposit Protection Rules',
      items: [
        "Landlords must protect your deposit in a government-approved scheme within 30 days of receiving it",
        'You must receive written details (Prescribed Information) of the scheme',
        'Approved schemes: Deposit Protection Service, MyDeposits, Tenancy Deposit Scheme',
        'Failure to protect your deposit entitles you to compensation of 1–3× the deposit amount',
      ],
    ),
    const SizedBox(height: 12),
    _RightCard(
      icon: Icons.block_outlined,
      color: _red,
      title: 'Deductions Must Be Justified',
      items: [
        'Only valid for damage beyond "fair wear and tear"',
        'Landlord must provide itemised evidence (receipts, photos)',
        'Cannot charge for pre-existing damage (check your check-in report)',
        'If disputed, use your scheme\'s free dispute resolution service',
      ],
    ),
    const SizedBox(height: 12),
    _RightCard(
      icon: Icons.check_circle_outline,
      color: _green,
      title: 'Getting Your Deposit Back',
      items: [
        "Landlord has 10 days to return your deposit after you both agree",
        'If disputed, submit evidence promptly — check-in photos are vital',
        'Adjudicator decisions are binding but can be appealed',
        'Small Claims Court is an option for deposits up to £10,000',
      ],
    ),
  ];

  // ── Eviction ─────────────────────────────────────────────────────────────────
  List<Widget> _buildEviction() => [
    _RightCard(
      icon: Icons.gavel_outlined,
      color: _amber,
      title: 'The law here is changing — check before you rely on it',
      items: [
        'The Renters\' Rights Act reforms how tenants can be evicted in England, '
            'including removing "no-fault" Section 21 evictions',
        'Different parts take effect at different times, and what applies to you '
            'depends on when your tenancy started',
        'Abode does not give legal advice — check the current position on gov.uk, '
            'or get free advice from Shelter or Citizens Advice',
        'Whatever the route, a landlord still cannot evict you without following '
            'the correct legal process',
      ],
    ),
    const SizedBox(height: 12),
    _RightCard(
      icon: Icons.report_problem_outlined,
      color: _red,
      title: 'Section 8 — Fault-Based Eviction',
      items: [
        'Must specify grounds (e.g. Ground 8 = 2+ months rent arrears)',
        'Notice period varies by ground (2 weeks to 2 months)',
        'Landlord must apply to court if you do not leave',
        'Mandatory grounds (e.g. Ground 8) mean court must grant possession',
        'Discretionary grounds — court decides based on circumstances',
      ],
    ),
    const SizedBox(height: 12),
    _RightCard(
      icon: Icons.shield_outlined,
      color: _green,
      title: 'Your Protections',
      items: [
        'A landlord cannot evict you without a court order',
        'Illegal eviction (changing locks, removing belongings) is a criminal offence',
        'You can remain in the property until a bailiff has a Warrant of Possession',
        'Retaliatory eviction after a repair complaint may be unlawful',
      ],
    ),
    const SizedBox(height: 12),
    _InfoBox(
      text:
          'If you receive an eviction notice, contact Citizens Advice, Shelter UK, or your local council housing team immediately. Do not assume you must leave.',
    ),
  ];

  // ── Privacy ──────────────────────────────────────────────────────────────────
  List<Widget> _buildPrivacy() => [
    _RightCard(
      icon: Icons.home_outlined,
      color: _teal,
      title: 'Right to Quiet Enjoyment',
      items: [
        "Your landlord must not interfere with your right to use the property",
        'Repeated unannounced visits or harassment is unlawful',
        'Landlord cannot enter without your consent, even for repairs',
        'Changing locks without notice during a tenancy is illegal',
      ],
    ),
    const SizedBox(height: 12),
    _RightCard(
      icon: Icons.door_front_door_outlined,
      color: _amber,
      title: 'Landlord Access Rules',
      items: [
        'Must give at least 24 hours written notice before visiting',
        'Access must be at a reasonable time (usually 8am–6pm)',
        'You have the right to refuse access — though persistent refusal may breach your tenancy',
        'Emergency access (gas leak, flooding) is allowed without notice',
      ],
    ),
    const SizedBox(height: 12),
    _RightCard(
      icon: Icons.lock_outline,
      color: _blue,
      title: 'Data & Privacy',
      items: [
        "Your personal data is protected under UK GDPR",
        'You can request to see the personal data held about you',
        'Landlord references you give consent to are lawful',
        'CCTV inside a property without consent is likely unlawful',
      ],
    ),
  ];

  // ── Standards ────────────────────────────────────────────────────────────────
  List<Widget> _buildStandards() => [
    _RightCard(
      icon: Icons.security_outlined,
      color: _green,
      title: 'Safety Requirements',
      items: [
        'Smoke alarms: must be fitted on every floor',
        'Carbon monoxide alarm: required in any room with a solid fuel appliance, or gas appliance (from 2022)',
        'Gas Safety Certificate: must be renewed annually, you must receive a copy',
        'EICR (electrical inspection): required every 5 years',
        'EPC rating: must be E or above (new tenancies). Check yours!',
      ],
    ),
    const SizedBox(height: 12),
    _RightCard(
      icon: Icons.water_damage_outlined,
      color: _amber,
      title: 'Damp, Mould & Hazards',
      items: [
        'Landlord must address hazards under the Housing Health and Safety Rating System (HHSRS)',
        "Awaab's Law applies to social housing (since Oct 2025). The government is consulting on extending it to private rentals.",
        'Category 1 hazards (e.g. dangerous boilers, severe damp) must be rectified urgently',
        'You can report unsafe housing to Environmental Health for a formal inspection',
      ],
    ),
    const SizedBox(height: 12),
    _RightCard(
      icon: Icons.apartment_outlined,
      color: _blue,
      title: 'HMO Rules',
      items: [
        'HMO (House in Multiple Occupation): 3+ unrelated people in a house',
        'Large HMOs (5+ people, 3+ storeys) need a mandatory licence',
        'Many councils require licences for smaller HMOs too',
        'HMOs must meet additional fire safety and room size standards',
        'Check your council\'s website to see if your property is licensed',
      ],
    ),
    const SizedBox(height: 12),
    _InfoBox(
      text:
          'For the latest updates on UK housing law, visit gov.uk/government/collections/private-renting or contact Shelter UK for free independent housing advice.',
    ),
  ];
}

// ─── Right card widget ────────────────────────────────────────────────────────
class _RightCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final List<String> items;
  const _RightCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 15),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  style:  TextStyle(
                      color: p.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 10),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 5, height: 5,
                  margin: const EdgeInsets.only(top: 5, right: 8),
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                Expanded(
                  child: Text(item,
                      style:  TextStyle(
                          color: p.sub, fontSize: 12, height: 1.4)),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }
}

// ─── Info box ─────────────────────────────────────────────────────────────────
class _InfoBox extends StatelessWidget {
  final String text;
  const _InfoBox({required this.text});

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _teal.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _teal.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: _teal, size: 15),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style:  TextStyle(
                    color: p.sub, fontSize: 12, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
// ─── Sources ─────────────────────────────────────────────────────────────────
// Shown under every tab. Guidance on legal matters needs to say where it came
// from and when it was last checked, otherwise a tenant has no way to tell
// whether it is current — which matters especially while eviction law is
// changing.
class _SourcesFooter extends StatelessWidget {
  const _SourcesFooter();

  static const _links = [
    ('GOV.UK — private renting', 'https://www.gov.uk/private-renting'),
    ('Shelter — free housing advice', 'https://england.shelter.org.uk/housing_advice'),
    ('Citizens Advice — renting', 'https://www.citizensadvice.org.uk/housing/'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.info_outline, size: 14, color: p.muted),
          const SizedBox(width: 7),
          Text('Where this comes from',
              style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8),
        Text(
          'A plain-English summary for England, not legal advice. Rules differ in '
          'Scotland, Wales and Northern Ireland, and eviction law is currently '
          'changing. Always check the official source for your situation.',
          style: TextStyle(color: p.sub, fontSize: 12, height: 1.5)),
        const SizedBox(height: 12),
        ..._links.map((l) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GestureDetector(
            onTap: () => launchUrl(Uri.parse(l.$2),
                mode: LaunchMode.externalApplication),
            child: Row(children: [
              Icon(Icons.open_in_new_rounded, size: 13, color: p.green),
              const SizedBox(width: 7),
              Expanded(child: Text(l.$1,
                  style: TextStyle(color: p.green, fontSize: 12.5,
                      fontWeight: FontWeight.w600))),
            ]),
          ),
        )),
      ]),
    );
  }
}
