import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';

// ── Web palette constants ─────────────────────────────────────────────────────
const Color wBg       = Color(0xFFF5F2EE);
const Color wSurface  = Color(0xFFFDFAF7);
const Color wBorder   = Color(0xFFE0DAD2);
const Color wText     = Color(0xFF1C1C1A);
const Color wTextSub  = Color(0xFF7A6E62);
const Color wGreen    = Color(0xFF2D6A2D);
const Color wDark     = Color(0xFF141E14);

// ── Web Navbar ────────────────────────────────────────────────────────────────

class WebNavbar extends StatelessWidget {
  const WebNavbar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      color: wDark,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        children: [
          const Text(
            'Abode',
            style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800),
          ),
          const Spacer(),
          TextButton(
            onPressed: () => context.push(AppRoutes.auth),
            child: const Text('Sign in',
                style: TextStyle(color: Colors.white70)),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () =>
                context.push('${AppRoutes.auth}?mode=signup'),
            style: ElevatedButton.styleFrom(backgroundColor: wGreen),
            child: const Text('Get started',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ── CTA Band ──────────────────────────────────────────────────────────────────

class WebCtaBand extends StatelessWidget {
  final String headline;
  final String? sub;
  const WebCtaBand({super.key, required this.headline, this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 64),
      color: const Color(0xFF2563EB),
      child: Column(
        children: [
          Text(headline,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  height: 1.2)),
          if (sub != null) ...[
            const SizedBox(height: 16),
            Text(sub!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 16)),
          ],
        ],
      ),
    );
  }
}

// ── Web Footer ────────────────────────────────────────────────────────────────

class WebFooter extends StatelessWidget {
  const WebFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: wDark,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: const Row(
        children: [
          Text('© 2025 Abode',
              style: TextStyle(color: Colors.white54, fontSize: 13)),
        ],
      ),
    );
  }
}
