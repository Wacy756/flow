import 'package:flow_app/core/widgets/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client.dart';
import '../models/incident_comment.dart';
import '../providers/dashboard_providers.dart';

// ─── Entry point ──────────────────────────────────────────────────────────────
Future<void> showIncidentCommentsSheet(
  BuildContext context, {
  required String incidentId,
  required String incidentTitle,
  required String role, // 'landlord' | 'tenant' | 'contractor' | 'agent'
}) {
  return showAdaptiveSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _IncidentCommentsSheet(
      incidentId: incidentId,
      incidentTitle: incidentTitle,
      role: role,
    ),
  );
}

// ─── Palette ──────────────────────────────────────────────────────────────────
const _bg      = Color(0xFF141416);
const _surface = Color(0xFF1C1C1F);
const _border  = Color(0xFF2A2A2E);
const _text    = Color(0xFFF0F0EE);
const _sub     = Color(0xFF888888);
const _green   = Color(0xFF22C55E);

// ─── Sheet ────────────────────────────────────────────────────────────────────
class _IncidentCommentsSheet extends ConsumerStatefulWidget {
  final String incidentId;
  final String incidentTitle;
  final String role;

  const _IncidentCommentsSheet({
    required this.incidentId,
    required this.incidentTitle,
    required this.role,
  });

  @override
  ConsumerState<_IncidentCommentsSheet> createState() => _State();
}

class _State extends ConsumerState<_IncidentCommentsSheet> {
  final _ctrl     = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _sending = false;

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final commentsAsync = ref.watch(incidentCommentsProvider(widget.incidentId));

    return Container(
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: _green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.chat_bubble_outline_rounded, color: _green, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Thread',
                        style: TextStyle(color: _text, fontSize: 16, fontWeight: FontWeight.w700)),
                      Text(widget.incidentTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _sub, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: _border),

          // Comments list
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.45,
              minHeight: 80,
            ),
            child: commentsAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(color: _green, strokeWidth: 2),
                ),
              ),
              error: (_, __) => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Could not load comments.', style: TextStyle(color: _sub)),
                ),
              ),
              data: (comments) {
                if (comments.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          width: 56, height: 56,
                          decoration: BoxDecoration(
                            color: _green.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _green.withValues(alpha: 0.15))),
                          child: const Icon(Icons.chat_bubble_outline_rounded,
                            color: _green, size: 24)),
                        const SizedBox(height: 14),
                        const Text('No messages yet',
                          style: TextStyle(color: _text, fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        const Text('Add a note below to start the thread',
                          style: TextStyle(color: _sub, fontSize: 12),
                          textAlign: TextAlign.center),
                      ]),
                    ),
                  );
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollCtrl.hasClients) {
                    _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
                  }
                });
                return ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  itemCount: comments.length,
                  itemBuilder: (_, i) => _CommentBubble(
                    comment: comments[i],
                    isOwn: comments[i].authorId == supabase.auth.currentUser?.id,
                  ),
                );
              },
            ),
          ),

          // Input
          Container(
            color: _surface,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: SafeArea(
              top: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _border),
                      ),
                      child: TextField(
                        controller: _ctrl,
                        style: const TextStyle(color: _text, fontSize: 14),
                        maxLines: 5,
                        minLines: 1,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Message…',
                          hintStyle: TextStyle(color: _sub, fontSize: 14),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 9),
                          isDense: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _sending ? null : _send,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: _sending ? _border : _green,
                        shape: BoxShape.circle,
                      ),
                      child: _sending
                          ? const Center(child: SizedBox(width: 16, height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)))
                          : const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    _ctrl.clear();

    await ref.read(postIncidentCommentProvider.notifier).post(
      incidentId: widget.incidentId,
      body: text,
      authorRole: widget.role,
    );

    setState(() => _sending = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
}

// ─── Comment bubble ───────────────────────────────────────────────────────────
class _CommentBubble extends StatelessWidget {
  final IncidentComment comment;
  final bool isOwn;
  const _CommentBubble({required this.comment, required this.isOwn});

  Color get _roleColor => switch (comment.authorRole) {
    'landlord'   => const Color(0xFF3B82F6),
    'agent'      => const Color(0xFFA855F7),
    'contractor' => const Color(0xFFF97316),
    _            => const Color(0xFF14B8A6), // tenant
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isOwn ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isOwn) ...[
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                color: _roleColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  comment.authorInitial,
                  style: TextStyle(color: _roleColor, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isOwn ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isOwn)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4, left: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(comment.authorDisplayName,
                          style: TextStyle(color: _roleColor, fontSize: 11, fontWeight: FontWeight.w700)),
                        const SizedBox(width: 6),
                        Text(comment.timeFormatted,
                          style: const TextStyle(color: _sub, fontSize: 10)),
                      ],
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isOwn ? _green.withValues(alpha: 0.15) : _surface,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(14),
                      topRight: const Radius.circular(14),
                      bottomLeft: Radius.circular(isOwn ? 14 : 4),
                      bottomRight: Radius.circular(isOwn ? 4 : 14),
                    ),
                    border: Border.all(
                      color: isOwn ? _green.withValues(alpha: 0.3) : _border,
                    ),
                  ),
                  child: Text(
                    comment.body,
                    style: TextStyle(
                      color: isOwn ? Color(0xFF86EFAC) : _text,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ),
                if (isOwn)
                  Padding(
                    padding: const EdgeInsets.only(top: 3, right: 2),
                    child: Text(comment.timeFormatted,
                      style: const TextStyle(color: _sub, fontSize: 10)),
                  ),
              ],
            ),
          ),
          if (isOwn) const SizedBox(width: 8),
        ],
      ),
    );
  }
}
