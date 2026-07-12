import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../models/message.dart';
import '../providers/agent_providers.dart';
import 'package:flow_app/core/widgets/abode_toast.dart';

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// ─── Chat view ────────────────────────────────────────────────────────────────
class ChatView extends ConsumerStatefulWidget {
  final String tenancyId;
  final String currentUserId;
  final String currentUserName;

  const ChatView({
    super.key,
    required this.tenancyId,
    required this.currentUserId,
    required this.currentUserName,
  });

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  final _scroll = ScrollController();
  final _input  = TextEditingController();
  String? _prevLastId;
  bool _sending = false;

  @override
  void dispose() {
    _scroll.dispose();
    _input.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    _input.clear();
    setState(() => _sending = true);
    try {
      await ref.read(sendMessageProvider.notifier).send(
        tenancyId:  widget.tenancyId,
        content:    text,
        senderName: widget.currentUserName,
      );
    } catch (_) {
      // Restore the text so the message isn't lost, and let the user retry.
      if (mounted) {
        _input.text = text;
        showAbodeToast(context, 'Couldn’t send — check your connection and try again.', isError: true);
      }
    } finally {
      // Always reset, even if send threw — the button must never get stuck.
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final messagesAsync = ref.watch(messagesStreamProvider(widget.tenancyId));
    final messages = messagesAsync.valueOrNull ?? [];

    if (messages.isNotEmpty && messages.last.id != _prevLastId) {
      _prevLastId = messages.last.id;
      _scrollToBottom();
    }

    return Column(children: [
      Expanded(
        child: messages.isEmpty
            ? _EmptyChat(p: p)
            : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                itemCount: messages.length,
                itemBuilder: (context, i) {
                  final msg   = messages[i];
                  final isMe  = msg.senderId == widget.currentUserId;
                  final prev  = i > 0 ? messages[i - 1] : null;
                  final next  = i < messages.length - 1 ? messages[i + 1] : null;
                  final isFirst = prev == null || prev.senderId != msg.senderId;
                  final isLast  = next == null || next.senderId != msg.senderId;
                  final showDate =
                      prev == null || !_sameDay(msg.createdAt, prev.createdAt);

                  final bubble = _Bubble(
                    message:    msg,
                    isMe:       isMe,
                    isFirst:    isFirst,
                    isLast:     isLast,
                    showSender: !isMe && isFirst,
                    showTime:   isLast,
                  );

                  if (!showDate) return bubble;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DateSeparator(date: msg.createdAt, p: p),
                      bubble,
                    ],
                  );
                },
              ),
      ),
      _InputBar(controller: _input, sending: _sending, onSend: _send, p: p),
    ]);
  }
}

// ─── Date separator ───────────────────────────────────────────────────────────
class _DateSeparator extends StatelessWidget {
  final DateTime date;
  final AbodePalette p;
  const _DateSeparator({required this.date, required this.p});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    final String label;
    if (_sameDay(date, now)) {
      label = 'Today';
    } else if (_sameDay(date, yesterday)) {
      label = 'Yesterday';
    } else {
      label = DateFormat('d MMMM yyyy').format(date);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(children: [
        Expanded(child: Container(height: 0.5, color: p.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(label,
              style: TextStyle(
                  color: p.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.1)),
        ),
        Expanded(child: Container(height: 0.5, color: p.border)),
      ]),
    );
  }
}

// ─── Empty chat state ─────────────────────────────────────────────────────────
class _EmptyChat extends StatelessWidget {
  final AbodePalette p;
  const _EmptyChat({required this.p});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 64, height: 64,
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border)),
        child: Icon(Icons.chat_bubble_outline_rounded, color: p.muted, size: 28)),
      const SizedBox(height: 14),
      Text('No messages yet',
        style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text('Start the conversation below',
        style: TextStyle(color: p.muted, fontSize: 13)),
    ]),
  );
}

// ─── Message bubble ───────────────────────────────────────────────────────────
class _Bubble extends StatelessWidget {
  final Message message;
  final bool isMe;
  final bool isFirst;
  final bool isLast;
  final bool showSender;
  final bool showTime;

  const _Bubble({
    required this.message,
    required this.isMe,
    required this.isFirst,
    required this.isLast,
    required this.showSender,
    required this.showTime,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    const r = 18.0;
    const tail = 4.0;

    return Padding(
      padding: EdgeInsets.only(
        top: isFirst ? 10 : 2,
        bottom: isLast ? 2 : 1,
      ),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxWidth: (MediaQuery.of(context).size.width * 0.72).clamp(0.0, 600.0)),
          child: Column(
            crossAxisAlignment:
                isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (showSender)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: Text(
                    message.senderName,
                    style: TextStyle(
                        color: p.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500),
                  ),
                ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                decoration: BoxDecoration(
                  color: isMe ? p.green : p.card,
                  border: isMe
                      ? null
                      : Border.all(color: p.border.withValues(alpha: 0.7)),
                  borderRadius: BorderRadius.only(
                    topLeft:
                        Radius.circular(!isMe && isFirst ? tail : r),
                    topRight:
                        Radius.circular(isMe && isFirst ? tail : r),
                    bottomLeft:
                        Radius.circular(!isMe && isLast ? tail : r),
                    bottomRight:
                        Radius.circular(isMe && isLast ? tail : r),
                  ),
                ),
                child: Text(
                  message.content,
                  style: TextStyle(
                      color: isMe ? Colors.white : p.text,
                      fontSize: 14,
                      height: 1.4),
                ),
              ),
              if (showTime)
                Padding(
                  padding: EdgeInsets.only(
                    top: 4,
                    left: isMe ? 0 : 4,
                    right: isMe ? 4 : 0,
                    bottom: 6,
                  ),
                  child: Text(
                    DateFormat('HH:mm').format(message.createdAt),
                    style: TextStyle(color: p.muted, fontSize: 10)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Input bar ────────────────────────────────────────────────────────────────
class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  final AbodePalette p;

  const _InputBar({
    required this.controller,
    required this.sending,
    required this.onSend,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 10, 16, MediaQuery.of(context).viewInsets.bottom + 14),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border, width: 0.5)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.border),
            ),
            child: TextField(
              controller: controller,
              style: TextStyle(color: p.text, fontSize: 14),
              maxLines: 5,
              minLines: 1,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Message…',
                hintStyle: TextStyle(color: p.muted, fontSize: 14),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
                isDense: true,
              ),
              onSubmitted: (_) => onSend(),
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: sending ? null : onSend,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: sending ? p.border : p.green,
              shape: BoxShape.circle,
            ),
            child: sending
                ? Center(
                    child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white)))
                : const Icon(Icons.arrow_upward_rounded,
                    color: Colors.white, size: 20),
          ),
        ),
      ]),
    );
  }
}
