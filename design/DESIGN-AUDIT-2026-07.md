# Abode — Total Design Audit & Direction
**July 2026 · design lead pass · evidence-first**

Evidence base: live captures of the marketing site (desktop 1280 + 390px), the Flutter app's public surfaces (landing, auth in all states, incl. captured transition bugs), full source read of `lib/core/theme`, `lib/core/widgets`, router, splash, dashboards (landlord/tenant/contractor/agent), email templates, PDF service, and the marketing codebase. Authenticated dashboard pixels were blocked by a **production signup outage** (see P0-1) — those areas are audited from source, which carries the motion/state/copy truth anyway.

---

## PHASE 2 — AUDIT

### Scores

| Area | Score | One-liner |
|---|---|---|
| Structure & hierarchy | **6.5/10** | The desktop shell (role sidebar + Action Center rail) is genuinely good; inside it, everything is the same 14px card row — no density contrast between a £1,250 arrears row and a "rate this job" nudge. |
| Typography | **5/10** | One family (Inter), one personality (w800 tight-tracked headers), fetched at runtime from Google. The 48px w200 tabular stat numerals are the only distinctive typographic idea in the product. |
| Colour | **5/10** | Seven accent hues with no semantic contract — green means brand, success, money, AND "tenant role"; blue means landlord AND info. Light theme exists but is nobody's default and untested in corners. |
| Motion | **4/10** | Good primitives (Pressable, AnimatedPage, a genuinely nice splash) but no system: 25+ distinct durations, tab switches hard-snap, zero reduced-motion support, and the auth screen ships two visible transition bugs. |
| States | **6/10** | Skeletons and empty states exist almost everywhere (better than most), with retry actions. Quality varies; error copy is generic; success moments are static. |
| Micro-detail | **4/10** | 15 different corner radii in active use (301×12, 267×10, 160×14, 150×20, 117×8, 30×9, 13×11, 6×13…). Enter doesn't submit forms. Focus rings are near-invisible. Toasts overlap the primary CTA. |
| Copy voice | **6/10** | Marketing voice is genuinely good ("Stop running your rentals from WhatsApp", "the calm way"). App copy drifts (incident/issue/job/maintenance for the same object) and one fabricated quote poisons the well. |
| Peripheral surfaces | **3/10** | Black-screen boot, no 404 on either property, static tab title, single generic OG image, PDF fonts fetched at render time. (Emails are the exception: 7/10, coherent and calm.) |
| Accessibility | **2/10** | Every Flutter semantics node has an **empty label** — role cards, tabs, buttons are unreadable to screen readers. The ToS sentence reads aloud as "you agree to our _ and _." No reduced-motion path. |
| Marketing site craft | **7/10** | Fast (system fonts, no framework), coherent tokens, reveal-on-scroll respects reduced-motion. Docked for honesty issues below. |

### Trust-killers found (the P0 list)

1. **Signups are broken in production.** `POST /auth/v1/signup` → 500. Supabase SMTP returns `535 Authentication credentials invalid` — the confirmation email can't send, so **no new user can register**. Found live during this audit. Fix the Resend/SMTP credentials in Supabase Auth settings before touching a single pixel.
2. **Fabricated testimonial** on the auth screen: *"Abode has made managing my portfolio so much easier." — Verified landlord, London* ([auth_screen.dart](lib/features/auth/screens/auth_screen.dart)). Pre-revenue product, invented "verified" customer. A sceptical landlord who senses this is fake is gone forever — and they can sense it.
3. **Fake store badges.** Homepage + phone-showcase sections render App Store / Google Play badges that link to… the web signup ([index.astro:196](../abode-marketing/src/pages/index.astro)). If the apps aren't in the stores, this is a lie in Apple's trade dress.
4. **Pricing contradicts itself across surfaces.** Astro site: "first property free, then from £3.50/mo". Flutter-rendered landing (app.useabode.co.uk `/`): "From £9/mo for landlords". Two marketing sites, one product, two prices. (Root cause: the entire marketing site is duplicated inside the Flutter app — `lib/features/marketing/` — and has drifted.)
5. **The CanvasKit boot is a pure black screen** (captured). No logo, no progress. On a 3G landlord laptop this is 5–10 seconds of "the site is broken."
6. **Auth screen at short viewports (~784px) clips the primary CTA with no scroll** — Create account is unreachable (captured; had to Tab-focus to reach it). Enter doesn't submit either.
7. **Visible transition bugs on auth**: headline cross-fades render "Welcome back"/"Create your account" overlapping; switching to Sign In leaves the role grid + Full Name field mid-collapse (both captured).
8. **Router error page**: bare `Page not found: GoException(...)` — leaks internals. Marketing site has no 404 at all.
9. **Theme state**: hard-defaults to dark, ignores OS preference, and isn't persisted — a light-mode user gets a black app on every single load.
10. **Toast collisions**: bottom-centre toast renders on top of the submit button / password field (captured twice), is `IgnorePointer` (undismissable), fixed 3s.
11. **Role-card copy truncates at desktop width**: "Own & manage proper…", "Rent & manage tenanc…" (captured).
12. **Empty accessibility labels across the app** — see score above. Legal exposure, not just polish (Equality Act service provision).

### AI-slop tells (file-referenced)

- **A component literally named `_BentoStat`** ([landlord_dashboard.dart:1680](lib/features/dashboard/screens/landlord_dashboard.dart)). Bento grid of identical stat tiles = the 2024–25 template look.
- **Uniform card treatment for wildly different stakes**: an Awaab's Law deadline, a pet request, and "rate this job" are the same 14-radius bordered card with an icon-in-tinted-square. Nothing screams "this one can get you prosecuted."
- **Icon-in-tinted-rounded-square** repeated ~everywhere (`p.X.withValues(alpha:0.12)` background + accent icon) — the single most generated-looking pattern in the app.
- **Ambient drifting radial gradients + faint grid overlay** on the marketing body ([global.css:47-60](../abode-marketing/src/styles/global.css)) — tasteful execution, but it's the stock "dark SaaS atmosphere" recipe.
- **Radius entropy** (15 values) and **duration entropy** (25+ values) — the signature of code generated locally without a system.
- **Same browser-frame mockup with the same five fake rows** reused on homepage, landlords page, "how it works" — one asset stretched thin.
- **Generic greeting header** ("Good morning, Design") + bell + settings — fine, but indistinguishable from every dashboard template shipped since 2023.
- The one **counter-signal** worth keeping: 48px weight-200 tabular numerals for money. That's a real idea. Build on it.

### Motion audit (exhaustive inventory)

**Exists today:**

| Surface | What | Duration/curve | Verdict |
|---|---|---|---|
| Splash | Logo scale 0.62→1 easeOutBack, wordmark slide, tag fade, sequenced | 620/480/380ms | The best motion in the product. Keep as the reference. |
| Route transitions | Fade 250ms easeOut; auth slide-in 380ms easeOutCubic; marketing: none | Inconsistent siblings | OK bones |
| AnimatedPage | Fade + 3% up-slide on first build, 400ms | easeOut/easeOutCubic | Good, under-used |
| StaggeredList | 60ms stagger, 350ms items | uncapped | Good; cap stagger at ~6 items for 20-property lists |
| Pressable | Scale 0.97, 100ms | easeOut | Good, but applied inconsistently (many `GestureDetector`s bypass it) |
| Toast | 220ms slide+fade in, 3s hold | easeOut | Entrance fine; placement/dismissal broken |
| Segmented control | AnimatedContainer 180ms | linear default | The pill should slide between segments, not repaint |
| Tab switches (all dashboards) | `setState` snap | — | The single biggest missing transition in the app |
| Auth mode switch | Cross-fades with no layout coordination | — | Actively broken (captured) |
| Skeletons | Shimmer (418-line custom impl) | — | Present; verify sweep direction/speed consistency |
| dd-complete (GoCardless return) | Static icon, 3s auto-redirect | — | A money moment with zero ceremony, and 3s is too fast to read two sentences |
| ?gc=connected / ?clerk_booking=success returns | Silent | — | Nothing acknowledges success at all |
| Reduced motion | — | — | **Zero support in the app** (0 references; marketing site does respect it) |

**Missing where motion would carry meaning:** rent row flips to "paid" (should tick + settle), mandate activates, incident status advances (reported→quoted→booked→done deserves a physical hand-off), empty→first-item (list should welcome the first property, not just re-render), destructive confirmations (dialog should feel heavier — slower entrance, dimmer barrier), first rent collected (once-ever landmark moment), count-up on money stats after load.

**Proposed motion system** (Flutter-cheap, CanvasKit-safe — opacity/transform only, never animate blur/shadow/layout):

- **Durations (4, named):** `swift` 120ms (hover/press/toggles) · `standard` 200ms (state changes, tab content cross-fade, chips) · `deliberate` 320ms (sheets, dialogs, route fades, list entrances) · `landmark` 600ms (splash, first-rent-collected, mandate-active — once-per-session ceremonies).
- **Easings (3):** `enter` = easeOutCubic (things arriving) · `morph` = easeInOut (in-place changes) · `spring` = easeOutBack clamped ~1.05 overshoot (success + money moments ONLY — scarcity is what makes it feel meaningful).
- **Rules:** entrances = fade + 8–12px slide, exits = fade-only at 60% of entrance duration; never animate parent and child simultaneously; stagger 40ms, cap 6; every `AnimationController` gated by a `MotionScope` that collapses durations to zero when `MediaQuery.disableAnimations` is true.
- **Implementation:** one `lib/core/theme/motion.dart` with `AbodeMotion.swift/standard/deliberate/landmark` + curves; migrate by find-replace of raw `Duration(milliseconds: …)`.

### Copy voice guide

**Voice:** a competent letting agent who happens to be your friend — plain English, UK-specific, concrete nouns, never chirpy, never legalese. Rules: no "seamlessly/effortlessly" (currently zero — keep it that way); one term per concept (**repair** to tenants/landlords, **job** only in contractor context, **tenancy** never "lease"); errors say what happened + what to do; numbers are specific ("£1,250 · 3 days late", never "recently").

15 real rewrites:

| # | Before (real string) | After |
|---|---|---|
| 1 | "Something went wrong. Please try again." | "We couldn't create your account. Try again in a minute — if it keeps failing, email help@useabode.co.uk." |
| 2 | "Page not found: GoException(no routes for location…)" | "This page doesn't exist. **Back to your dashboard →**" |
| 3 | "— Verified landlord, London" | *(delete — never fabricate; replace panel with a real product stat: "Tracks Gas Safety, EICR, EPC and deposit deadlines automatically")* |
| 4 | "Incorrect email or password." | "That email and password don't match. Check them, or reset your password." |
| 5 | "No messages yet / Active tenancies will appear here" | "No conversations yet. Invite your tenant and their thread starts here." |
| 6 | "Add a property first to track compliance." | "Compliance tracking starts with a property. Add your first one — it takes a minute." |
| 7 | "Could not load compliance data" | "We couldn't load your compliance records. Check your connection and retry." |
| 8 | "I am a..." | "I'm a…" |
| 9 | "Manage tenancies end-to-end" | "Every tenancy, from move-in to deposit return" |
| 10 | "Handle deposits & check-ins" | "Deposits protected, check-ins recorded" |
| 11 | "Property management for everyone" (meta/OG) | "The one place your rentals live" |
| 12 | "Your mandate is being set up. Your landlord will be notified once it's active." | "Direct Debit authorised. We're setting up your mandate with GoCardless — your landlord is told the moment it's live." |
| 13 | "Set up rent tracking" | "Set the rent schedule for 8 Carter St" *(name the property — generic nudges get ignored)* |
| 14 | "All clear" (maintenance empty) | Keep — this is the right voice. Add: "Last issue resolved 12 May." when history exists |
| 15 | "From £9/mo for landlords" (Flutter landing) | "First property free, then from £3.50/mo each" *(single source of truth)* |

### Structure, states, micro-detail — remaining findings

- **Desktop shell is a keeper**: sidebar / content / 284px Action Center rail. The rail is the product's best structural idea (it's the "what do I do now" answer). It deserves visual promotion, not parity with content cards.
- **Overview** mixes 5 tile stats + action list + activity — hierarchy is flat; the eye has no entry point. One number should dominate (money or risk, contextually).
- **Empty states** teach reasonably well (with action buttons) — good bones, inconsistent execution between dashboards (four different `_EmptyState` implementations, four different icon treatments).
- **Long data untested**: rent ledger and property lists are plain `ListView`s; 200 rows will scroll fine (Flutter virtualises) but StaggeredList animates *every* item — with 20 properties the last card waits 1.2s+ to appear.
- **Numbers**: `intl` NumberFormat used for £ (good); date formats vary (`d MMM yyyy` vs relative); "days late" logic exists — needs a single `formatters.dart`.
- **Web niceties absent**: no cursor pointer discipline audit, default scrollbars on dark surfaces, text-selection colour default, no keyboard shortcuts anywhere, no per-route `document.title`.
- **Emails (7/10)**: consistent, calm, correct fallbacks. Dark-only — renders heavy in Gmail light mode; consider a light variant later (P2).
- **PDF service**: clean layout; fonts fetched from Google at render time (`PdfGoogleFonts.interRegular()`) — bundle TTFs so a Section 13 notice can't fail offline (a legal document that needs a network to typeset is a liability).
- **`/inspect` token page**: functional; needs the same empty/expired-token care as auth.

---

## PHASE 3 — DIRECTION

Three candidates, one recommendation. All keep AbodePalette's two-theme structure and evolve rather than replace.

### A. **LEDGER** — "a bank statement you don't dread" ⭐ RECOMMENDED
*References: Mercury (dashboard restraint), Copilot Money (numbers-first warmth), FT/UK broadsheet (serif authority for a 55-year-old).*

- **Type pairing (bundled, no runtime Google Fonts):** **Inter variable** for UI + **Fraunces variable** (opsz axis) for display — headlines, the 48px money numerals, marketing H1s. Fraunces at high optical size reads "established institution with taste", not "startup". Tabular Inter for every table figure.
- **Palette evolution:** keep both themes; make **light the flagship** (system-default + persisted). Light: warm paper `#FAFAF7` bg (from cold `#F5F5F7`), ink `#17170F`. Dark: keep near-blacks. **Demote the seven accents to a semantic contract**: `brand-green` (actions only), `money-positive`, `risk-red` (legal/arrears only — nothing else may be red), `warn-amber` (countdowns), neutral ink for everything else. Role accents survive only as a 3px sidebar identity stripe, not as card decoration.
- **Density stance:** denser than today in tables (ledger rows 40px), *more* generous around the one hero number per screen. Contrast in density = hierarchy.
- **Radius/shadow/border:** collapse 15 radii → scale of **4 / 8 / 12 / 20** (chips / inputs+buttons / cards / sheets). Hairline borders carry structure; shadow only on floating layers (sheets, popovers) — cards go shadowless in light mode.
- **Motion personality:** the system above, tuned quiet — `standard` fades dominate; the clamped spring appears exclusively on money-in and compliance-resolved.
- **Illustration/empty states:** no illustration. Typographic empty states (large Fraunces line + one action) + real micro-diagrams (a miniature ledger row, a countdown dial) drawn in the app's own components.
- **Voice:** the guide above, deadpan-warm.
- **Why it wins:** it's the only direction aimed at the stated judge — a sceptical 55-year-old with 4 properties and rent to lose. It also gives design engineers something screenshot-able: serif-money-numerals on paper-white is a look nobody in UK proptech owns. OpenRent looks like classifieds, Arthur looks like enterprise; this looks like a private bank.

### B. **FREEHOLD** — British-institutional modern
*References: Monzo Business × GOV.UK clarity × Linear finish.* Single sans (Inter), extreme weight contrast, green stripped to one action colour, 8px-grid squares, GOV.UK-style form patterns, motion at 120/200 only. Safest, fastest to execute, most accessible — but it stays "a very clean website"; it will never be *THE* website, and it concedes the personality war.

### C. **HOUSEPROUD** — warm editorial
*References: & Other Stories editorial layouts, Airbnb pre-2020 warmth.* Fraunces everywhere, cream paper, hand-drawn empty states, generous white space. Most distinctive, best marketing, but the wrong risk profile for arrears-and-Awaab's-Law contexts — worried people need calm, not charm. Elements worth stealing: its marketing homepage art direction feeds A.

### Marketing strategy (applies under direction A)

- **Positioning:** keep the category claim but make it concrete. Against OpenRent (transactions: adverts, referencing) and Arthur/Alphaletz (portfolio enterprise): **"The system of record for self-managing landlords."** Tagline evolution: *"The one place your rentals live."* The WhatsApp hero line stays — it's the best sentence either codebase contains.
- **Homepage message hierarchy:** 1) WhatsApp hook (pain) → 2) *live product proof* (see hero below) → 3) compliance authority (Awaab's Law/RRA countdown content — the fear that actually moves this buyer) → 4) money (rent collection + banded pricing honesty) → 5) roles → 6) CTA. Cut: fake store badges (until real), one of the two identical browser-frame sections.
- **Hero concept — "the ledger settles":** left column: kicker pill → H1 (Fraunces, "WhatsApp." keeps the marker highlight) → 18-word subline → primary CTA + "Watch it work ↓" → reassurance microline. Right: a real app frame (screenshot pipeline, not hand-faked rows) where a 3-beat loop plays: rent row lands with the clamped spring tick → gas-cert countdown ticks 14→13 days with an amber pulse → repair card slides reported→booked. 4s per beat, pauses on hover, static composite under reduced-motion. It demos *the actual promise* — things resolving themselves — instead of decorating.
- **Social proof, pre-revenue, honest:** authority not testimony — (1) "Tracks the deadlines in the Renters' Rights Act 2025 & Awaab's Law" with a real changelog link ("compliance updated within days of guidance"), (2) live product counters only if real, (3) founder line ("Built in the UK by people who've chased rent at 9pm"), (4) beta badge kept — honesty is the moat at this stage. Zero invented humans.
- **Pricing page psychology (banded per-property):** anchor against agents ("Full management costs ~10% of rent — £150/mo on a £1,500 rent. Abode is £3.50."). Interactive slider: N properties → monthly total, bands shown as loyalty discounts ("11th property onwards: £3.00"). First-property-free reframed as "run your first property free forever — upgrade when you add the second." Per-band bullets identical except the delta. FAQ handles the "why per-property" objection directly.
- **SEO/meta basics:** per-page unique title/description (audit found shared boilerplate), per-page OG images (template-generated: page title on brand card), JSON-LD (`SoftwareApplication`, `FAQPage` on pricing), canonical tags, and a real 404. Speed is already strong (system fonts, no JS framework) — keep Fraunces as `font-display: swap` subset woff2 (~30KB) to protect it.

---

## PHASE 4 — EXECUTION PLAN (for approval)

### P0 — Trust-killers (immediate, no design dependency; ~1 focused day)
1. **Fix Supabase SMTP** (Resend credentials) — signups are down. *(Needs your Resend dashboard; I can't rotate keys.)*
2. Delete fabricated testimonial (auth screen) → replace with real product-fact panel.
3. Remove/park store badges until apps ship.
4. Kill pricing drift: Flutter landing pages redirect to (or mirror single-source constants of) the Astro site copy.
5. Branded HTML boot screen in `web/index.html` (logo + pulse on `#0C0C0E`, inline CSS, no JS deps) — kills the black screen.
6. Auth screen: scrollable form + Enter-to-submit + fix the two captured transition bugs + un-truncate role cards.
7. Styled 404s: Flutter `errorBuilder` + Astro `404.astro`.
8. `ThemeMode.system` default + persist via `shared_preferences`.
9. Toast: move above safe-area/CTAs, tap-to-dismiss.
10. Semantics pass: labels on every interactive element (role cards, tabs, icon buttons, ToS links).

### P1 — Flagship proof (chosen direction applied end-to-end; ~1–2 weeks)
- `lib/core/theme/` evolution: bundled Inter+Fraunces, semantic colour contract, radius scale (4/8/12/20), `motion.dart` (swift/standard/deliberate/landmark + MotionScope reduced-motion gate).
- **Landlord dashboard** rebuilt in the direction: one dominant number per screen, promoted Action Center, ledger-style tables, tab cross-fades, money/compliance spring moments, staggers capped, skeleton polish — both themes, 390px + desktop, `flutter analyze` clean, CanvasKit frame-time check on every new animation.
- **Marketing homepage**: Fraunces display, "ledger settles" hero, honesty-based proof section, per-page meta/OG, 404.
- GoCardless/Stripe/clerk return moments: designed acknowledgement screens (landmark motion, no auto-redirect under 6s).

### P2 — Long tail (rolling)
Tenant/contractor/agent dashboards on the new system → onboarding wizards → settings → copy glossary sweep (incident→repair) → `formatters.dart` (dates, £, pluralisation, "N days late") → per-route page titles → PDF font bundling + light email variant → `/inspect` polish → keyboard shortcuts + focus rings + scrollbar/selection styling → long-data passes (200-row ledger, 20-property stagger caps) → per-page OG generation.

### Approval needed before I start mass edits
1. **Direction:** A (Ledger) as recommended? (B and C remain documented alternatives.)
2. **P0 list:** approve as scoped? Item 1 (SMTP) needs your Resend/Supabase dashboard access — or hand me the key and I'll wire it.
3. **Default theme:** switching flagship to light-first (system-following) is a visible product change — confirm.
4. **Unblock authenticated captures:** either fix SMTP (then I self-serve a test account) or run this one-liner in the Supabase SQL editor so I can screenshot the real dashboards for the P1 before/after:
   `update auth.users set email_confirmed_at = now() where email = 'bradsdolbs+abode-design-audit@gmail.com';`
