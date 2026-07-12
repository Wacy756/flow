import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flow_app/core/theme/app_colors.dart';

// ── Entry point ───────────────────────────────────────────────────────────────

void showAgentSearchSheet(BuildContext context) {
  showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AgentSearchSheet(),
  );
}

// ── Search sheet ─────────────────────────────────────────────────────────────

class _AgentSearchSheet extends ConsumerStatefulWidget {
  const _AgentSearchSheet();

  @override
  ConsumerState<_AgentSearchSheet> createState() => _AgentSearchSheetState();
}

class _AgentSearchSheetState extends ConsumerState<_AgentSearchSheet> {
  final _queryCtrl = TextEditingController();

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: p.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _queryCtrl,
              autofocus: true,
              style: TextStyle(color: p.text),
              decoration: InputDecoration(
                hintText: 'Search tenancies, people, incidents…',
                hintStyle: TextStyle(color: p.muted),
                prefixIcon: Icon(Icons.search, color: p.muted),
                filled: true,
                fillColor: p.card,
                border: OutlineInputBorder(
                  borderSide: BorderSide(color: p.border),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Center(
              child: Text('Search results will appear here.',
                  style: TextStyle(color: p.sub)),
            ),
          ),
        ],
      ),
    );
  }
}
