import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  ABODE MARKETING KIT
//  Shared palette, chrome (nav/footer/page shell), device frames, motion, and
//  faithful recreations of real product panels — so every marketing page is
//  built from the actual product, not generic icon grids.
// ═══════════════════════════════════════════════════════════════════════════

// ── Palette — light-first (rationale in /.impeccable.md) ─────────────────────
// This audience is self-managing UK landlords checking compliance and rent in
// daylight, not developers. Every comparable UK product (Monzo, Starling,
// Revolut, Wise, GoCardless) is light-first; dark-with-glowing-accents is the
// developer-tool aesthetic and mismatches the reader.
//
// Neutrals are tinted toward the brand green hue rather than being pure grey,
// and we never use pure #000/#FFF — neither occurs in nature and both read as
// harsh. `kGreen` is the on-light green, contrast-safe for text and CTAs;
// `kGreenBrand` is the app's true brand green, reserved for fills, dots and
// glows sitting on a tinted chip.
const kBg        = Color(0xFFF4F7F4);
const kSurface   = Color(0xFFFBFCFA);
const kCard      = Color(0xFFFDFEFC);
const kBorder    = Color(0xFFE2E8E3);
const kBorderB   = Color(0xFFD2DBD4);
const kText      = Color(0xFF0E1512);
const kSub       = Color(0xFF55605A);
const kMuted     = Color(0xFF8A948E);
const kGreen     = Color(0xFF15803D);
const kGreenDim  = Color(0xFF166534);
const kGreenBrand = Color(0xFF22C55E);

// A single dark band before the footer supplies the page's tonal rhythm — the
// old page was one flat value top to bottom, so nothing could read as more
// important than anything else.
const kInk       = Color(0xFF0B120F);
const kInkText   = Color(0xFFF0F4F1);
const kInkSub    = Color(0xFF93A09A);
const kInkBorder = Color(0xFF1E2823);

// Semantic / per-role accents. Hues match the real dashboards exactly so the
// marketing site and the product agree — landlord blue, tenant teal,
// contractor orange, agent purple. These are identity, never decoration.
// `*On` variants are darkened for text-on-light contrast.
const kRed      = Color(0xFFB91C1C);
const kAmber    = Color(0xFFB45309);
// Brand-true amber, for use on the dark product shot rather than on the page.
const kAmberBrand = Color(0xFFF59E0B);
const kBlue     = Color(0xFF3B82F6);
const kTeal     = Color(0xFF14B8A6);
const kPurple   = Color(0xFFA855F7);
const kOrange   = Color(0xFFF97316);
const kBlueOn   = Color(0xFF1D4ED8);
const kTealOn   = Color(0xFF0F766E);
const kPurpleOn = Color(0xFF7E22CE);
const kOrangeOn = Color(0xFFC2410C);

bool kIsWide(BuildContext c) => MediaQuery.of(c).size.width >= 900;
bool kIsMobile(BuildContext c) => MediaQuery.of(c).size.width < 768;

// ── Max-width wrapper ────────────────────────────────────────────────────────
class MaxWidthBox extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsets? padding;
  const MaxWidthBox({super.key, required this.child, this.maxWidth = 1180, this.padding});

  @override
  Widget build(BuildContext context) {
    final h = kIsMobile(context) ? 22.0 : 48.0;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ?? EdgeInsets.symmetric(horizontal: h),
          child: child,
        ),
      ),
    );
  }
}

// ── Eyebrow kicker ─────────────────────────────────────────────────────────
// Accent dot + sentence-case label. Deliberately NOT all-caps/letter-spaced —
// that treatment is the single most recognisable "template" tell.
class Eyebrow extends StatelessWidget {
  final String label;
  final Color color;
  const Eyebrow(this.label, {super.key, this.color = kGreen});

  static const _acronyms = {'uk', 'epc', 'eicr', 'dps', 'tds', 'cp12', 'faq'};

  String get _cased {
    if (label.isEmpty) return label;
    var s = label.toLowerCase();
    s = s[0].toUpperCase() + s.substring(1);
    for (final a in _acronyms) {
      s = s.replaceAll(RegExp('\\b$a\\b', caseSensitive: false), a.toUpperCase());
    }
    return s;
  }

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 9),
          Text(_cased,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color, letterSpacing: -0.1)),
        ],
      );
}

// ── Split section header ──────────────────────────────────────────────────────
// Title on the left, supporting copy on the right (desktop) / stacked (mobile).
// Breaks the centred-everything rhythm that reads as a template.
class SplitHeader extends StatelessWidget {
  final String eyebrow, title, supporting;
  final Color accent;
  const SplitHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.supporting,
    this.accent = kGreen,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    final titleCol = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Eyebrow(eyebrow, color: accent),
      const SizedBox(height: 16),
      Text(title,
          style: TextStyle(
              fontSize: mobile ? 30 : 42, fontWeight: FontWeight.w700, color: kText, letterSpacing: -1.2, height: 1.1)),
    ]);
    final supp = Text(supporting, style: const TextStyle(fontSize: 16, color: kSub, height: 1.6));
    if (mobile) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        titleCol,
        const SizedBox(height: 16),
        supp,
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(flex: 3, child: titleCol),
      const SizedBox(width: 48),
      Expanded(flex: 2, child: Padding(padding: const EdgeInsets.only(bottom: 6), child: supp)),
    ]);
  }
}

// ── Logo mark ─────────────────────────────────────────────────────────────────
class AbodeMark extends StatelessWidget {
  final double size;
  const AbodeMark({super.key, this.size = 32});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: kGreen,
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
        child: CustomPaint(painter: _MarkPainter()),
      );
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final f = s / 48.0;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.055
      ..strokeCap = StrokeCap.round;
    for (final row in [
      [14.0, 24.0, 24.0, 18.0, 34.0, 24.0, 1.0],
      [14.0, 31.0, 24.0, 25.0, 34.0, 31.0, 0.45],
    ]) {
      stroke.color = Colors.white.withOpacity(row[6]);
      canvas.drawPath(
        Path()
          ..moveTo(row[0] * f, row[1] * f)
          ..cubicTo(row[0] * f, row[1] * f, row[2] * f, row[3] * f, row[4] * f, row[5] * f),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Primary / ghost CTA ─────────────────────────────────────────────────────
class CtaButton extends StatefulWidget {
  final String label;
  final bool filled;
  final VoidCallback onTap;
  final IconData? trailingIcon;

  /// Set on the dark CTA band: the on-light green goes muddy against near-black,
  /// so that one placement uses the brand green instead.
  final bool onInk;

  const CtaButton({
    super.key,
    required this.label,
    required this.onTap,
    this.filled = true,
    this.trailingIcon,
    this.onInk = false,
  });

  @override
  State<CtaButton> createState() => _CtaButtonState();
}

class _CtaButtonState extends State<CtaButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
          decoration: BoxDecoration(
            color: widget.filled
                ? (widget.onInk
                    ? (_hover ? kGreen : kGreenBrand)
                    : (_hover ? kGreenDim : kGreen))
                // Ghost hover tints toward the ink, not white — the page ground
                // is light, so a white wash would be invisible.
                : (_hover ? kText.withOpacity(0.04) : Colors.transparent),
            borderRadius: BorderRadius.circular(10),
            border: widget.filled ? null : Border.all(color: kBorderB),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: widget.filled ? FontWeight.w600 : FontWeight.w500,
                  color: widget.filled ? Colors.white : kText,
                  letterSpacing: -0.2,
                ),
              ),
              if (widget.trailingIcon != null) ...[
                const SizedBox(width: 7),
                Icon(widget.trailingIcon, size: 15, color: widget.filled ? Colors.white : kSub),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  PAGE SHELL — sticky nav + scroll + footer, responsive
// ═══════════════════════════════════════════════════════════════════════════

class MarketingPage extends StatefulWidget {
  /// Section widgets, stacked vertically under the nav.
  final List<Widget> sections;
  const MarketingPage({super.key, required this.sections});

  @override
  State<MarketingPage> createState() => _MarketingPageState();
}

class _MarketingPageState extends State<MarketingPage> {
  final _scroll = ScrollController();
  bool _solid = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final s = _scroll.offset > 40;
      if (s != _solid) setState(() => _solid = s);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: _scroll,
            child: Column(
              children: [
                const SizedBox(height: 72),
                // Each section in its own layer → canvaskit composites cached
                // layers on scroll instead of repainting the whole page.
                for (final s in widget.sections) RepaintBoundary(child: s),
                const RepaintBoundary(child: MarketingFooter()),
              ],
            ),
          ),
          Positioned(
            top: 0, left: 0, right: 0,
            child: MarketingNav(solid: _solid),
          ),
        ],
      ),
    );
  }
}

// Shared nav/footer link list (label, route).
const List<(String, String)> kMarketingLinks = [
  ('Landlords', AppRoutes.landlords),
  ('Tenants', AppRoutes.tenants),
  ('Contractors', AppRoutes.contractors),
  ('Agents', AppRoutes.agents),
  ('Pricing', AppRoutes.pricing),
];

// ── Nav ───────────────────────────────────────────────────────────────────────
class MarketingNav extends StatelessWidget {
  final bool solid;
  const MarketingNav({super.key, required this.solid});

  @override
  Widget build(BuildContext context) {
    // Collapse the link row early so five links + actions never overflow.
    final compact = MediaQuery.of(context).size.width < 940;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 64,
      decoration: BoxDecoration(
        color: solid ? kBg.withOpacity(0.92) : Colors.transparent,
        border: solid ? const Border(bottom: BorderSide(color: kBorder)) : null,
      ),
      child: MaxWidthBox(
        child: Row(
          children: [
            GestureDetector(
              onTap: () => context.go(AppRoutes.landing),
              child: Row(
                children: [
                  const AbodeMark(size: 30),
                  const SizedBox(width: 10),
                  const Text('Abode',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700, color: kText, letterSpacing: -0.3)),
                ],
              ),
            ),
            const Spacer(),
            if (!compact) ...[
              for (final l in kMarketingLinks) _NavLink(l.$1, l.$2),
              const SizedBox(width: 18),
              GestureDetector(
                onTap: () => context.go('${AppRoutes.auth}?mode=signin'),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Text('Sign in',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: kSub)),
                ),
              ),
              const SizedBox(width: 6),
              CtaButton(label: 'Get started free', onTap: () => context.go(AppRoutes.auth)),
            ] else ...[
              _MenuButton(onTap: () => _showMobileMenu(context)),
              const SizedBox(width: 10),
              CtaButton(label: 'Get started', onTap: () => context.go(AppRoutes.auth)),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Mobile menu ───────────────────────────────────────────────────────────────
class _MenuButton extends StatelessWidget {
  final VoidCallback onTap;
  const _MenuButton({required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40, height: 40,
          decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(11), border: Border.all(color: kBorder)),
          child: const Icon(Icons.menu_rounded, color: kText, size: 22),
        ),
      );
}

void _showMobileMenu(BuildContext context) {
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close menu',
    barrierColor: Colors.black.withOpacity(0.55),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (ctx, _, __) => Align(
      alignment: Alignment.topCenter,
      child: Material(
        color: kBg,
        child: SafeArea(
          bottom: false,
          child: Container(
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kBorder))),
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 48,
                  child: Row(children: [
                    const AbodeMark(size: 30),
                    const SizedBox(width: 10),
                    const Text('Abode',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kText, letterSpacing: -0.3)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(11), border: Border.all(color: kBorder)),
                        child: const Icon(Icons.close_rounded, color: kText, size: 20),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 10),
                for (final l in kMarketingLinks)
                  _MobileMenuRow(label: l.$1, onTap: () {
                    Navigator.of(ctx).pop();
                    context.go(l.$2);
                  }),
                const SizedBox(height: 8),
                Container(height: 1, color: kBorder),
                const SizedBox(height: 14),
                _MobileMenuRow(
                    label: 'Sign in',
                    muted: true,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      context.go('${AppRoutes.auth}?mode=signin');
                    }),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.go(AppRoutes.auth);
                  },
                  child: Container(
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(12)),
                    child: const Text('Get started free',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, anim, _, child) {
      final t = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: t,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, -0.03), end: Offset.zero).animate(t),
          child: child,
        ),
      );
    },
  );
}

class _MobileMenuRow extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool muted;
  const _MobileMenuRow({required this.label, required this.onTap, this.muted = false});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(children: [
            Text(label,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: muted ? kSub : kText, letterSpacing: -0.3)),
            const Spacer(),
            const Icon(Icons.arrow_outward_rounded, size: 18, color: kMuted),
          ]),
        ),
      );
}

class _NavLink extends StatefulWidget {
  final String label;
  final String route;
  const _NavLink(this.label, this.route);

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () => context.go(widget.route),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: _hover ? kText : kSub,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Footer ──────────────────────────────────────────────────────────────────
class MarketingFooter extends StatelessWidget {
  const MarketingFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    final cols = [
      ('Product', kMarketingLinks),
      ('Company', const [('About', null), ('Contact', null)]),
      ('Legal', const [('Privacy', null), ('Terms', null), ('Cookies', null)]),
    ];

    final brand = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: const [
          AbodeMark(size: 26),
          SizedBox(width: 8),
          Text('Abode',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kText, letterSpacing: -0.2)),
        ]),
        const SizedBox(height: 14),
        const Text('Property management that actually connects.',
            style: TextStyle(fontSize: 13, color: kMuted, height: 1.5)),
        const SizedBox(height: 10),
        const Text('Made in the UK', style: TextStyle(fontSize: 13, color: kMuted)),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 56),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: kBorder))),
      child: MaxWidthBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (mobile) ...[
              brand,
              const SizedBox(height: 32),
              // Two columns side by side reads better than a tall single stack.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _FooterCol(title: cols[0].$1, links: cols[0].$2)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FooterCol(title: cols[1].$1, links: cols[1].$2),
                        const SizedBox(height: 24),
                        _FooterCol(title: cols[2].$1, links: cols[2].$2),
                      ],
                    ),
                  ),
                ],
              ),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: brand),
                  const SizedBox(width: 32),
                  for (final c in cols) Expanded(child: _FooterCol(title: c.$1, links: c.$2)),
                ],
              ),
            const SizedBox(height: 40),
            Container(height: 1, color: kBorder),
            const SizedBox(height: 20),
            if (mobile)
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                Text('© 2026 Abode. All rights reserved.', style: TextStyle(fontSize: 13, color: kMuted)),
                SizedBox(height: 6),
                Text('useabode.co.uk', style: TextStyle(fontSize: 13, color: kMuted)),
              ])
            else
              Row(children: [
                Text('© ${DateTime.now().year} Abode. All rights reserved.',
                    style: const TextStyle(fontSize: 13, color: kMuted)),
                const Spacer(),
                const Text('useabode.co.uk', style: TextStyle(fontSize: 13, color: kMuted)),
              ]),
          ],
        ),
      ),
    );
  }
}

class _FooterCol extends StatelessWidget {
  final String title;
  final List<(String, String?)> links;
  const _FooterCol({required this.title, required this.links});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: kSub, letterSpacing: 0.3)),
        const SizedBox(height: 14),
        ...links.map((l) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: l.$2 != null ? () => context.go(l.$2!) : null,
                child: Text(l.$1, style: const TextStyle(fontSize: 13, color: kMuted)),
              ),
            )),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  MOTION — one signature reveal (fade + rise on scroll into view)
// ═══════════════════════════════════════════════════════════════════════════

class RevealOnScroll extends StatefulWidget {
  final Widget child;
  final double offsetY;
  const RevealOnScroll({super.key, required this.child, this.offsetY = 30});

  @override
  State<RevealOnScroll> createState() => _RevealOnScrollState();
}

class _RevealOnScrollState extends State<RevealOnScroll> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 560));
  ScrollPosition? _pos;
  bool _fired = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // No reveal animation on mobile — animating Opacity on big subtrees forces
    // a saveLayer every frame and is the main cause of scroll jank on phones.
    if (kIsMobile(context)) {
      _fired = true;
      return;
    }
    _pos?.removeListener(_check);
    _pos = Scrollable.maybeOf(context)?.position;
    _pos?.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_fired || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final dy = box.localToGlobal(Offset.zero).dy;
    final vh = MediaQuery.of(context).size.height;
    if (dy < vh * 0.9) {
      _fired = true;
      _pos?.removeListener(_check); // stop thrashing layout once revealed
      _c.forward();
    }
  }

  @override
  void dispose() {
    _pos?.removeListener(_check);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Mobile: no animation, just isolate paint for smooth scrolling.
    if (kIsMobile(context)) return RepaintBoundary(child: widget.child);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final t = Curves.easeOutCubic.transform(_c.value);
        // Opacity(1.0) and Transform(0) both short-circuit once settled, so
        // this is only expensive during the ~0.5s animation itself.
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, (1 - t) * widget.offsetY), child: child),
        );
      },
      child: RepaintBoundary(child: widget.child),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  DEVICE FRAMES — drawn, no images
// ═══════════════════════════════════════════════════════════════════════════

class BrowserFrame extends StatelessWidget {
  final Widget child;
  final String title;
  const BrowserFrame({super.key, required this.child, this.title = 'app.useabode.co.uk'});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
        boxShadow: [BoxShadow(color: kGreen.withOpacity(0.05), blurRadius: 28, offset: const Offset(0, 16))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kBorder))),
            child: Row(children: [
              _dot(), const SizedBox(width: 7), _dot(), const SizedBox(width: 7), _dot(),
              const SizedBox(width: 16),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: kSurface, borderRadius: BorderRadius.circular(7)),
                  child: Row(children: [
                    const Icon(Icons.lock_outline, size: 11, color: kMuted),
                    const SizedBox(width: 6),
                    Text(title, style: const TextStyle(fontSize: 12, color: kSub)),
                  ]),
                ),
              ),
            ]),
          ),
          Padding(padding: const EdgeInsets.all(18), child: child),
        ],
      ),
    ),
    );
  }

  static Widget _dot() =>
      Container(width: 11, height: 11, decoration: const BoxDecoration(color: Color(0xFF3A3A3E), shape: BoxShape.circle));
}

class PhoneFrame extends StatelessWidget {
  final Widget child;
  final double width;
  const PhoneFrame({super.key, required this.child, this.width = 300});

  @override
  Widget build(BuildContext context) {
    final h = width * 2.04;
    return Container(
      width: width,
      height: h,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF000000),
        borderRadius: BorderRadius.circular(46),
        border: Border.all(color: const Color(0xFF2C2C30), width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 30, offset: const Offset(0, 16))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: Container(
          color: kBg,
          child: Stack(
            children: [
              Positioned.fill(child: child),
              // Notch / dynamic island
              Align(
                alignment: const Alignment(0, -0.96),
                child: Container(
                  width: width * 0.32,
                  height: 26,
                  decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  APP STORE BUTTONS — drawn, no images
// ═══════════════════════════════════════════════════════════════════════════

class AppStoreButtons extends StatelessWidget {
  const AppStoreButtons({super.key});

  @override
  Widget build(BuildContext context) {
    // No fake store badges — the apps aren't in the stores yet.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CtaButton(label: 'Open Abode free', onTap: () => context.go(AppRoutes.auth)),
        const SizedBox(height: 10),
        const Text('Works in any browser · iPhone & Android apps coming soon',
            style: TextStyle(fontSize: 12.5, color: kSub)),
      ],
    );
  }
}

class _StoreButton extends StatefulWidget {
  final IconData icon;
  final String top, bottom;
  const _StoreButton({required this.icon, required this.top, required this.bottom});

  @override
  State<_StoreButton> createState() => _StoreButtonState();
}

class _StoreButtonState extends State<_StoreButton> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: _hover ? kBorderB : kBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.icon, color: kText, size: 26),
            const SizedBox(width: 11),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(widget.top, style: const TextStyle(fontSize: 10, color: kSub, letterSpacing: 0.3)),
                Text(widget.bottom,
                    style: const TextStyle(fontSize: 16, color: kText, fontWeight: FontWeight.w600, letterSpacing: -0.3)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  ALTERNATING FEATURE ROW — copy one side, real product panel the other
// ═══════════════════════════════════════════════════════════════════════════

class FeatureRow extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String body;
  final List<String> points;
  final Widget visual;
  final bool flip;
  final Color accent;
  const FeatureRow({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.visual,
    this.points = const [],
    this.flip = false,
    this.accent = kGreen,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = kIsMobile(context);
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(eyebrow, color: accent),
        const SizedBox(height: 14),
        Text(title,
            style: TextStyle(
                fontSize: mobile ? 26 : 32, fontWeight: FontWeight.w700, color: kText, letterSpacing: -0.8, height: 1.14)),
        const SizedBox(height: 14),
        Text(body, style: TextStyle(fontSize: mobile ? 15.5 : 16, color: kSub, height: 1.6)),
        if (points.isNotEmpty) ...[
          const SizedBox(height: 20),
          ...points.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Short accent rule instead of the ubiquitous check-tick.
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(width: 16, height: 2, color: accent),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Text(p, style: const TextStyle(fontSize: 14.5, color: kText, height: 1.5))),
                ]),
              )),
        ],
      ],
    );

    if (mobile) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: MaxWidthBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            copy,
            const SizedBox(height: 28),
            visual,
          ]),
        ),
      );
    }

    final children = flip
        ? [Expanded(child: visual), const SizedBox(width: 72), Expanded(child: copy)]
        : [Expanded(child: copy), const SizedBox(width: 72), Expanded(child: visual)];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64),
      child: MaxWidthBox(
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: children),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  SCENARIO CARD — replaces fabricated testimonials with honest use-cases
// ═══════════════════════════════════════════════════════════════════════════

class ScenarioCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String who;
  final String scenario;
  final String outcome;
  const ScenarioCard({
    super.key,
    required this.icon,
    required this.accent,
    required this.who,
    required this.scenario,
    required this.outcome,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(color: accent.withOpacity(0.14), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: accent, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(who,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: kText)),
            ),
          ]),
          const SizedBox(height: 18),
          Text(scenario, style: const TextStyle(fontSize: 15, color: kSub, height: 1.6)),
          const SizedBox(height: 16),
          Container(height: 1, color: kBorder),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.arrow_forward, size: 15, color: accent),
            const SizedBox(width: 9),
            Expanded(
              child: Text(outcome,
                  style: TextStyle(fontSize: 14, color: kText, height: 1.5, fontWeight: FontWeight.w500)),
            ),
          ]),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  PRODUCT PANEL RECREATIONS — faithful, static slices of the real app
// ═══════════════════════════════════════════════════════════════════════════

/// Revolut-style dark earnings card (mirrors contractor dashboard hero).
class EarningsCardMock extends StatelessWidget {
  const EarningsCardMock({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0E0F10), Color(0xFF070708)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF1C1A10)),
        boxShadow: [BoxShadow(color: const Color(0x20F59E0B), blurRadius: 22, offset: const Offset(0, 10))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: kAmber.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kAmber.withOpacity(0.25)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 6, height: 6, decoration: const BoxDecoration(color: kAmber, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              const Text('EARNINGS',
                  style: TextStyle(color: kAmber, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
            ]),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFFFBBF24).withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: const [
              Icon(Icons.star_rounded, size: 12, color: Color(0xFFFBBF24)),
              SizedBox(width: 3),
              Text('4.9', style: TextStyle(color: Color(0xFFFBBF24), fontSize: 12, fontWeight: FontWeight.w700)),
              SizedBox(width: 3),
              Text('(38)', style: TextStyle(color: Color(0xFF555560), fontSize: 10)),
            ]),
          ),
        ]),
        const SizedBox(height: 18),
        // Mirrors the real contractor dashboard: money received, not money
        // merely approved. Keep these labels in step with _EarningsHeroCard.
        const Text('PAID TO YOU',
            style: TextStyle(color: Color(0xFF4A4A52), fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.1)),
        const SizedBox(height: 4),
        const Text('£12,480',
            style: TextStyle(
                color: Colors.white,
                fontSize: 46,
                fontWeight: FontWeight.w200,
                letterSpacing: -2.5,
                height: 1.0)),
        const SizedBox(height: 6),
        const Text('38 jobs completed', style: TextStyle(color: Color(0xFF4A4A52), fontSize: 13)),
        const SizedBox(height: 16),
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: kGreen.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kGreen.withOpacity(0.2)),
            ),
            child: const Text('+£1,240 this month',
                style: TextStyle(color: kGreen, fontSize: 11, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: kAmber.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kAmber.withOpacity(0.25)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: const [
              Icon(Icons.schedule_rounded, size: 11, color: kAmber),
              SizedBox(width: 4),
              Text('£320 approved, awaiting payment',
                  style: TextStyle(color: kAmber, fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: const [
          Text('View payments',
              style: TextStyle(color: Color(0xFF666670), fontSize: 12, fontWeight: FontWeight.w500)),
          SizedBox(width: 4),
          Icon(Icons.arrow_forward_rounded, size: 13, color: Color(0xFF666670)),
        ]),
      ]),
    );
  }
}

/// Job pipeline bar (mirrors contractor dashboard).
class JobPipelineMock extends StatelessWidget {
  const JobPipelineMock({super.key});

  static const _stages = [
    ('Approved', 2, kBlue),
    ('Quoted', 1, kPurple),
    ('In progress', 3, kOrange),
    ('Done', 18, kGreen),
  ];

  @override
  Widget build(BuildContext context) {
    final total = _stages.fold<int>(0, (a, s) => a + s.$2);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: kBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Job pipeline', style: TextStyle(color: kText, fontSize: 13, fontWeight: FontWeight.w700)),
          Text('$total total', style: const TextStyle(color: kMuted, fontSize: 11)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          for (var i = 0; i < _stages.length; i++) ...[
            Expanded(
              child: Column(children: [
                Text('${_stages[i].$2}',
                    style: TextStyle(
                        color: _stages[i].$2 > 0 ? _stages[i].$3 : kMuted, fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(_stages[i].$1, textAlign: TextAlign.center, style: const TextStyle(color: kSub, fontSize: 10.5)),
              ]),
            ),
            if (i < _stages.length - 1) const Icon(Icons.chevron_right_rounded, color: kMuted, size: 15),
          ],
        ]),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Row(
            children: _stages
                .where((s) => s.$2 > 0)
                .map((s) => Expanded(flex: s.$2, child: Container(height: 6, color: s.$3)))
                .toList(),
          ),
        ),
      ]),
    );
  }
}

/// A single product list row (job / maintenance / payment).
class ProductRowMock extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String statusLabel;
  final Color statusColor;
  const ProductRowMock({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.statusLabel,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: kBorder)),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: iconColor.withOpacity(0.12), borderRadius: BorderRadius.circular(9)),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kText)),
            const SizedBox(height: 2),
            Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: kSub)),
          ]),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(color: statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
          child: Text(statusLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor)),
        ),
      ]),
    );
  }
}

/// Compliance certificate row with an expiry countdown chip.
class ComplianceRowMock extends StatelessWidget {
  final IconData icon;
  final String label;
  final String detail;
  final String chip;
  final Color color;
  const ComplianceRowMock({
    super.key,
    required this.icon,
    required this.label,
    required this.detail,
    required this.chip,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 11),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: kText)),
            Text(detail, style: const TextStyle(fontSize: 11.5, color: kSub)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
          child: Text(chip, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ),
      ]),
    );
  }
}

/// Recreated tenant home screen — for the phone frame on landing + tenant pages.
class TenantHomeScreenMock extends StatelessWidget {
  const TenantHomeScreenMock({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 44, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Hi, Daniel',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kText, letterSpacing: -0.5)),
        const Text('8 Carter Street, BS1', style: TextStyle(fontSize: 13, color: kSub)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: kCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: kGreen.withOpacity(0.3))),
          child: Row(children: [
            Container(
                width: 34, height: 34,
                decoration: BoxDecoration(color: kGreen.withOpacity(0.12), borderRadius: BorderRadius.circular(9)),
                child: const Icon(Icons.payments_outlined, color: kGreen, size: 17)),
            const SizedBox(width: 11),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
              Text('Next rent: £1,250', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kText)),
              Text('Due 1 Jul · in 6 days', style: TextStyle(fontSize: 11.5, color: kGreen)),
            ])),
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: kGreen.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                child: const Text('6 days', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: kGreen))),
          ]),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(12)),
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.add_rounded, color: Colors.white, size: 18),
            SizedBox(width: 7),
            Text('Report a repair', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Colors.white)),
          ]),
        ),
        const SizedBox(height: 18),
        const Text('Active', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kSub, letterSpacing: 0.4)),
        const SizedBox(height: 10),
        const ProductRowMock(
            icon: Icons.water_drop_outlined, iconColor: kBlue,
            title: 'Leaking tap', subtitle: 'Plumber confirmed · Tue 9am',
            statusLabel: 'Booked', statusColor: kOrange),
        const SizedBox(height: 10),
        const ProductRowMock(
            icon: Icons.description_outlined, iconColor: kPurple,
            title: 'Tenancy agreement', subtitle: 'Signed · 12 Jan 2026',
            statusLabel: 'Filed', statusColor: kGreen),
      ]),
    );
  }
}
