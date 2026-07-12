import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../models/tenancy.dart';
import '../providers/agent_providers.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/message_thread.dart';

class MessagingScreen extends ConsumerStatefulWidget {
  final String role;
  const MessagingScreen({super.key, required this.role});

  @override
  ConsumerState<MessagingScreen> createState() => _MessagingScreenState();
}

class _MessagingScreenState extends ConsumerState<MessagingScreen> {
  Tenancy? _selected;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String get _uid => supabase.auth.currentUser?.id ?? '';
  String get _uname {
    final u = supabase.auth.currentUser;
    return u?.userMetadata?['full_name'] as String? ?? u?.email ?? 'Me';
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final isDesktop = MediaQuery.of(context).size.width >= 700;
    final tenanciesAsync = widget.role == 'landlord'
        ? ref.watch(landlordTenanciesProvider)
        : widget.role == 'agent'
            ? ref.watch(agentTenanciesProvider)
            : ref.watch(tenantTenanciesProvider);

    return tenanciesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) =>
          Center(child: Text('Error: $e', style: TextStyle(color: p.red))),
      data: (tenancies) {
        if (tenancies.isEmpty) return _EmptyState(p: p);
        if (isDesktop) return _buildDesktop(p, tenancies);
        return _buildMobileList(p, tenancies);
      },
    );
  }

  // ── Desktop split-pane ───────────────────────────────────────────────────────
  Widget _buildDesktop(AbodePalette p, List<Tenancy> tenancies) {
    final active = _selected ?? tenancies.first;
    return Row(children: [
      Container(
        width: 280,
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(right: BorderSide(color: p.border, width: 0.5)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text('Messages',
                style: TextStyle(
                    color: p.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
            child: Container(
              height: 33,
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: p.border),
              ),
              child: Row(children: [
                const SizedBox(width: 10),
                Icon(Icons.search_rounded, color: p.muted, size: 15),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    style: TextStyle(color: p.text, fontSize: 12.5),
                    decoration: InputDecoration(
                      hintText: 'Search conversations',
                      hintStyle: TextStyle(color: p.muted, fontSize: 12.5),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchCtrl.clear();
                      setState(() => _searchQuery = '');
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Icon(Icons.close, color: p.muted, size: 14),
                    ),
                  ),
              ]),
            ),
          ),
          Divider(height: 1, color: p.border),
          Expanded(
            child: Builder(builder: (ctx) {
              final filtered = tenancies.where((t) {
                if (_searchQuery.isEmpty) return true;
                final name = (widget.role == 'landlord' || widget.role == 'agent'
                    ? t.tenant?.fullName ?? ''
                    : t.landlordName ?? '').toLowerCase();
                return name.contains(_searchQuery) ||
                    t.addressOneLiner.toLowerCase().contains(_searchQuery);
              }).toList();
              if (filtered.isEmpty) {
                return Center(child: Text('No conversations found',
                    style: TextStyle(color: p.muted, fontSize: 13)));
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 4),
                itemCount: filtered.length,
                itemBuilder: (_, i) {
                  final t = filtered[i];
                  final name = widget.role == 'landlord' || widget.role == 'agent'
                      ? t.tenant?.fullName ?? 'Tenant'
                      : t.landlordName ?? 'Landlord';
                  return _DesktopConvTile(
                    name: name,
                    address: t.addressOneLiner,
                    isActive: t.tenancyId == active.tenancyId,
                    onTap: () => setState(() => _selected = t),
                    p: p,
                  );
                },
              );
            }),
          ),
        ]),
      ),
      Expanded(
        child: _EmbeddedChatPane(
          key: ValueKey(active.tenancyId),
          tenancy: active,
          role: widget.role,
          currentUserId: _uid,
          currentUserName: _uname,
          p: p,
        ),
      ),
    ]);
  }

  // ── Mobile list ──────────────────────────────────────────────────────────────
  Widget _buildMobileList(AbodePalette p, List<Tenancy> tenancies) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: tenancies.length,
      separatorBuilder: (_, i) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _MobileConvTile(
        tenancy: tenancies[i],
        role: widget.role,
        currentUserId: _uid,
        currentUserName: _uname,
        p: p,
      ),
    );
  }
}

// ─── Empty state ──────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final AbodePalette p;
  const _EmptyState({required this.p});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.border),
            ),
            child: Icon(Icons.chat_bubble_outline_rounded,
                color: p.muted, size: 28),
          ),
          const SizedBox(height: 14),
          Text('No messages yet',
              style: TextStyle(
                  color: p.text, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Active tenancies will appear here',
              style: TextStyle(color: p.muted, fontSize: 13)),
        ]),
      );
}

// ─── Desktop conversation tile ────────────────────────────────────────────────
class _DesktopConvTile extends StatefulWidget {
  final String name;
  final String address;
  final bool isActive;
  final VoidCallback onTap;
  final AbodePalette p;
  const _DesktopConvTile({
    required this.name,
    required this.address,
    required this.isActive,
    required this.onTap,
    required this.p,
  });
  @override
  State<_DesktopConvTile> createState() => _DesktopConvTileState();
}

class _DesktopConvTileState extends State<_DesktopConvTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final initial = widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?';
    final Color bg = widget.isActive
        ? p.blue.withValues(alpha: 0.1)
        : _hover
            ? p.text.withValues(alpha: 0.04)
            : Colors.transparent;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 130),
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: p.blue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
                border: widget.isActive
                    ? Border.all(color: p.blue.withValues(alpha: 0.3))
                    : null,
              ),
              child: Center(
                child: Text(initial,
                    style: TextStyle(
                        color: p.blue,
                        fontSize: 15,
                        fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.name,
                        style: TextStyle(
                            color: p.text,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.1),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 1),
                    Text(widget.address,
                        style: TextStyle(color: p.muted, fontSize: 11.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ]),
            ),
            if (widget.isActive)
              Container(
                width: 7,
                height: 7,
                decoration:
                    BoxDecoration(color: p.blue, shape: BoxShape.circle),
              ),
          ]),
        ),
      ),
    );
  }
}

// ─── Desktop embedded chat pane ───────────────────────────────────────────────
class _EmbeddedChatPane extends StatelessWidget {
  final Tenancy tenancy;
  final String role;
  final String currentUserId;
  final String currentUserName;
  final AbodePalette p;
  const _EmbeddedChatPane({
    super.key,
    required this.tenancy,
    required this.role,
    required this.currentUserId,
    required this.currentUserName,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    final name = role == 'landlord' || role == 'agent'
        ? tenancy.tenant?.fullName ?? 'Tenant'
        : tenancy.landlordName ?? 'Landlord';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Column(children: [
      Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(bottom: BorderSide(color: p.border, width: 0.5)),
        ),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: p.blue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(initial,
                  style: TextStyle(
                      color: p.blue,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(name,
                      style: TextStyle(
                          color: p.text,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3)),
                  Text(tenancy.addressOneLiner,
                      style: TextStyle(color: p.muted, fontSize: 11.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ]),
          ),
        ]),
      ),
      Expanded(
        child: ChatView(
          tenancyId: tenancy.tenancyId,
          currentUserId: currentUserId,
          currentUserName: currentUserName,
        ),
      ),
    ]);
  }
}

// ─── Mobile conversation tile ─────────────────────────────────────────────────
class _MobileConvTile extends StatelessWidget {
  final Tenancy tenancy;
  final String role;
  final String currentUserId;
  final String currentUserName;
  final AbodePalette p;
  const _MobileConvTile({
    required this.tenancy,
    required this.role,
    required this.currentUserId,
    required this.currentUserName,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    final name = role == 'landlord' || role == 'agent'
        ? tenancy.tenant?.fullName ?? 'Tenant'
        : tenancy.landlordName ?? 'Landlord';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => _MobileChatScreen(
            tenancyId: tenancy.tenancyId,
            currentUserId: currentUserId,
            currentUserName: currentUserName,
            title: name,
            address: tenancy.addressOneLiner,
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
          boxShadow: p.cardShadow,
        ),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: p.blue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(initial,
                  style: TextStyle(
                      color: p.blue,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: TextStyle(
                          color: p.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2)),
                  const SizedBox(height: 2),
                  Text(tenancy.addressOneLiner,
                      style: TextStyle(color: p.sub, fontSize: 12.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ]),
          ),
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: p.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: p.blue.withValues(alpha: 0.2)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.chat_bubble_outline_rounded,
                  size: 12, color: p.blue),
              const SizedBox(width: 4),
              Text('Open',
                  style: TextStyle(
                      color: p.blue,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ─── Mobile full-screen chat ──────────────────────────────────────────────────
class _MobileChatScreen extends StatelessWidget {
  final String tenancyId;
  final String currentUserId;
  final String currentUserName;
  final String title;
  final String address;
  const _MobileChatScreen({
    required this.tenancyId,
    required this.currentUserId,
    required this.currentUserName,
    required this.title,
    required this.address,
  });

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final initial = title.isNotEmpty ? title[0].toUpperCase() : '?';
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: p.sub, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.blue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(initial,
                  style: TextStyle(
                      color: p.blue,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: p.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3)),
                  if (address.isNotEmpty)
                    Text(address,
                        style: TextStyle(color: p.muted, fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                ]),
          ),
        ]),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: p.border),
        ),
      ),
      body: ChatView(
        tenancyId: tenancyId,
        currentUserId: currentUserId,
        currentUserName: currentUserName,
      ),
    );
  }
}
