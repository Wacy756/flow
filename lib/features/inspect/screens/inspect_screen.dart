import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;

import '../../../core/supabase/supabase_client.dart';
import '../../../core/theme/app_theme.dart';

// ── Entry point ──────────────────────────────────────────────────────────────

class InspectScreen extends StatefulWidget {
  final String token;
  const InspectScreen({super.key, required this.token});

  @override
  State<InspectScreen> createState() => _InspectScreenState();
}

class _InspectScreenState extends State<InspectScreen> {
  _PageState _page = const _Loading();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await supabase.rpc(
        'get_check_in_property',
        params: {'p_token': widget.token},
      );
      final data = res as Map<String, dynamic>;
      if (data['error'] != null) {
        setState(() => _page = _Err(data['error'] as String));
        return;
      }
      final prop = data['property'] as Map<String, dynamic>;
      final usedAt = data['used_at'] != null
          ? DateTime.parse(data['used_at'] as String)
          : null;
      setState(() => _page = _Ready(property: prop, usedAt: usedAt));
    } catch (_) {
      setState(() => _page = const _Err('unknown'));
    }
  }

  void _onStarted(DateTime at) {
    final current = _page;
    if (current is _Ready) {
      setState(() => _page = _Ready(property: current.property, usedAt: at));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Header(),
                  const SizedBox(height: 40),
                  _buildBody(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final p = _page;
    return switch (p) {
      _Loading() => const Padding(
          padding: EdgeInsets.only(top: 80),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      _Err(:final code) => _ErrorView(code: code),
      _Ready(:final property, :final usedAt) => _PropertyView(
          token: widget.token,
          property: property,
          usedAt: usedAt,
          onStarted: _onStarted,
        ),
    };
  }
}

// ── Page states ───────────────────────────────────────────────────────────────

sealed class _PageState {
  const _PageState();
}

class _Loading extends _PageState {
  const _Loading();
}

class _Err extends _PageState {
  final String code;
  const _Err(this.code);
}

class _Ready extends _PageState {
  final Map<String, dynamic> property;
  final DateTime? usedAt;
  _Ready({required this.property, required this.usedAt});
}

// ── Header ────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _AbodeLogo(size: 36),
        const SizedBox(width: 10),
        Text(
          'Abode',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}

// ── Abode logo (replicates favicon.svg) ──────────────────────────────────────

class _AbodeLogo extends StatelessWidget {
  final double size;
  const _AbodeLogo({this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF22C55E),
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: CustomPaint(painter: _LogoPainter()),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 48;
    final sy = size.height / 48;

    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * (2.6 / 48)
      ..strokeCap = StrokeCap.round;

    // Top arc: M14 24 C14 24 24 18 34 24
    canvas.drawPath(
      Path()
        ..moveTo(14 * sx, 24 * sy)
        ..cubicTo(14 * sx, 24 * sy, 24 * sx, 18 * sy, 34 * sx, 24 * sy),
      base..color = Colors.white,
    );

    // Bottom arc (45% opacity): M14 31 C14 31 24 25 34 31
    canvas.drawPath(
      Path()
        ..moveTo(14 * sx, 31 * sy)
        ..cubicTo(14 * sx, 31 * sy, 24 * sx, 25 * sy, 34 * sx, 31 * sy),
      base..color = Colors.white.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Error view ────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String code;
  const _ErrorView({required this.code});

  @override
  Widget build(BuildContext context) {
    final (icon, title, body) = switch (code) {
      'not_found' => (
          Icons.link_off_rounded,
          'Link not found',
          'This inspection link doesn\'t exist. Check the URL with your landlord.',
        ),
      'expired' => (
          Icons.timer_off_rounded,
          'Link expired',
          'This inspection link has expired. Ask your landlord to generate a new one.',
        ),
      _ => (
          Icons.error_outline_rounded,
          'Something went wrong',
          'Unable to load this link. Try again or contact your landlord.',
        ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.bgSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border, width: 0.5),
          ),
          child: Icon(icon, size: 32, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 20),
        Text(title,
            style: GoogleFonts.inter(
              fontSize: 24, fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary, letterSpacing: -0.5,
            )),
        const SizedBox(height: 8),
        Text(body,
            style: GoogleFonts.inter(
              fontSize: 15, color: AppTheme.textSecondary, height: 1.5,
            )),
      ],
    );
  }
}

// ── Main property + check-in view ────────────────────────────────────────────

class _PropertyView extends StatefulWidget {
  final String token;
  final Map<String, dynamic> property;
  final DateTime? usedAt;
  final void Function(DateTime) onStarted;

  const _PropertyView({
    required this.token,
    required this.property,
    required this.usedAt,
    required this.onStarted,
  });

  @override
  State<_PropertyView> createState() => _PropertyViewState();
}

class _PropertyViewState extends State<_PropertyView> {
  bool _starting = false;
  _UploadState _upload = const _UploadIdle();

  String get _address {
    final parts = [
      widget.property['address_line_1'],
      widget.property['address_line_2'],
      widget.property['address_line_3'],
      widget.property['town'],
      widget.property['postcode'],
    ].whereType<String>().where((s) => s.isNotEmpty).toList();
    return parts.join(', ');
  }

  String get _subtitle {
    final beds = widget.property['num_bedrooms'];
    final baths = widget.property['num_bathrooms'];
    final type = (widget.property['property_type'] as String?)?.toLowerCase();
    final furnishing = (widget.property['furnishing'] as String?)?.toLowerCase();
    return [
      if (beds != null) '$beds bed',
      if (baths != null) '$baths bath',
      if (type != null) type,
      if (furnishing != null && furnishing != 'unknown') furnishing,
    ].join(' · ');
  }

  Future<void> _begin() async {
    setState(() => _starting = true);
    try {
      await supabase.rpc('use_check_in_token', params: {'p_token': widget.token});
      final now = DateTime.now();
      widget.onStarted(now);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _pickAndUpload() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'heic'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    if (file.bytes == null) return;

    setState(() => _upload = _UploadProgress(file.name));

    try {
      final ext = file.name.split('.').last.toLowerCase();
      final storagePath = '${widget.token}/report.$ext';

      await supabase.storage
          .from('check-in-reports')
          .uploadBinary(storagePath, file.bytes!,
              fileOptions: FileOptions(contentType: _mimeType(ext)));

      await supabase.rpc('save_check_in_report', params: {
        'p_token': widget.token,
        'p_storage_path': storagePath,
      });

      setState(() => _upload = const _UploadDone());
    } catch (e) {
      setState(() => _upload = _UploadError(e.toString()));
    }
  }

  String _mimeType(String ext) => switch (ext) {
        'pdf' => 'application/pdf',
        'png' => 'image/png',
        'heic' => 'image/heic',
        _ => 'image/jpeg',
      };

  @override
  Widget build(BuildContext context) {
    final started = widget.usedAt != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Property hero ──
        Text(
          'Property Inspection',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppTheme.primary,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _address,
          style: GoogleFonts.inter(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
            letterSpacing: -0.6,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _subtitle,
          style: GoogleFonts.inter(
              fontSize: 14, color: AppTheme.textSecondary, height: 1.4),
        ),

        const SizedBox(height: 24),

        // ── Detail card ──
        _DetailCard(property: widget.property),

        const SizedBox(height: 32),
        Divider(color: AppTheme.border, thickness: 0.5),
        const SizedBox(height: 32),

        // ── Step 1: Begin inspection ──
        _StepLabel(number: '1', title: 'Confirm you are on site'),
        const SizedBox(height: 16),

        if (!started) ...[
          Text(
            'Tap below once you\'ve arrived at the property. This records the start time of your inspection.',
            style: GoogleFonts.inter(
                fontSize: 14, color: AppTheme.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _starting ? null : _begin,
              child: _starting
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Begin Inspection'),
            ),
          ),
        ] else ...[
          _GreenBadge(
            icon: Icons.check_circle_rounded,
            label: 'Inspection started',
          ),
          const SizedBox(height: 32),
          Divider(color: AppTheme.border, thickness: 0.5),
          const SizedBox(height: 32),

          // ── Step 2: Upload report ──
          _StepLabel(number: '2', title: 'Upload your check-in report'),
          const SizedBox(height: 8),
          Text(
            'Upload your completed check-in report. Accepted formats: PDF, JPG, PNG.',
            style: GoogleFonts.inter(
                fontSize: 14, color: AppTheme.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 16),
          _UploadArea(
            state: _upload,
            onTap: _pickAndUpload,
          ),
        ],

        const SizedBox(height: 48),

        // ── Footer ──
        Center(
          child: Text(
            'Powered by Abode · useabode.co.uk',
            style: GoogleFonts.inter(
                fontSize: 12, color: AppTheme.textSecondary),
          ),
        ),
      ],
    );
  }
}

// ── Detail card ───────────────────────────────────────────────────────────────

class _DetailCard extends StatelessWidget {
  final Map<String, dynamic> property;
  const _DetailCard({required this.property});

  @override
  Widget build(BuildContext context) {
    final furnishing =
        (property['furnishing'] as String?)?.toLowerCase() ?? '';
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border, width: 0.5),
      ),
      child: Column(
        children: [
          _DetailRow(Icons.home_work_rounded, 'Type',
              _cap(property['property_type'] as String? ?? '—'),
              first: true),
          _divider(),
          _DetailRow(Icons.bed_rounded, 'Bedrooms',
              '${property['num_bedrooms'] ?? '—'}'),
          _divider(),
          _DetailRow(Icons.bathtub_rounded, 'Bathrooms',
              '${property['num_bathrooms'] ?? '—'}'),
          if (furnishing.isNotEmpty && furnishing != 'unknown') ...[
            _divider(),
            _DetailRow(Icons.chair_rounded, 'Furnishing', _cap(furnishing),
                last: true),
          ],
        ],
      ),
    );
  }

  Widget _divider() =>
      Divider(height: 0, thickness: 0.5, color: AppTheme.border);

  String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool first;
  final bool last;

  const _DetailRow(this.icon, this.label, this.value,
      {this.first = false, this.last = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 18, right: 18,
        top: first ? 18 : 14,
        bottom: last ? 18 : 14,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.textSecondary),
          const SizedBox(width: 12),
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 14, color: AppTheme.textSecondary)),
          const Spacer(),
          Text(value,
              style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary)),
        ],
      ),
    );
  }
}

// ── Upload states ─────────────────────────────────────────────────────────────

sealed class _UploadState {
  const _UploadState();
}

class _UploadIdle extends _UploadState {
  const _UploadIdle();
}

class _UploadProgress extends _UploadState {
  final String filename;
  _UploadProgress(this.filename);
}

class _UploadDone extends _UploadState {
  const _UploadDone();
}

class _UploadError extends _UploadState {
  final String message;
  _UploadError(this.message);
}

// ── Upload area ───────────────────────────────────────────────────────────────

class _UploadArea extends StatelessWidget {
  final _UploadState state;
  final VoidCallback onTap;
  const _UploadArea({required this.state, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (state is _UploadDone) {
      return _GreenBadge(
        icon: Icons.cloud_done_rounded,
        label: 'Report uploaded — your landlord has been notified.',
      );
    }

    return GestureDetector(
      onTap: state is _UploadProgress ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        decoration: BoxDecoration(
          color: AppTheme.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: state is _UploadError
                ? const Color(0xFFEF4444)
                : AppTheme.border,
            width: state is _UploadProgress ? 1 : 0.5,
          ),
        ),
        child: Column(
          children: [
            if (state is _UploadProgress) ...[
              const SizedBox(
                width: 28, height: 28,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(height: 12),
              Text(
                'Uploading ${(state as _UploadProgress).filename}…',
                style: GoogleFonts.inter(
                    fontSize: 14, color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
            ] else if (state is _UploadError) ...[
              Icon(Icons.error_outline_rounded,
                  size: 28, color: const Color(0xFFEF4444)),
              const SizedBox(height: 12),
              Text('Upload failed — tap to try again.',
                  style: GoogleFonts.inter(
                      fontSize: 14, color: const Color(0xFFEF4444)),
                  textAlign: TextAlign.center),
            ] else ...[
              _DashedUploadIcon(),
              const SizedBox(height: 12),
              Text(
                'Tap to choose a file',
                style: GoogleFonts.inter(
                  fontSize: 15, fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text('PDF, JPG or PNG · max 50 MB',
                  style: GoogleFonts.inter(
                      fontSize: 12, color: AppTheme.textSecondary)),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashedUploadIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(56, 56),
      painter: _DashedBorderPainter(),
      child: SizedBox(
        width: 56, height: 56,
        child: Center(
          child: Icon(Icons.upload_file_rounded,
              size: 26, color: AppTheme.textSecondary),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const dashLen = 5.0;
    const gapLen = 4.0;
    const r = 14.0;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(r),
    );

    final path = Path()..addRRect(rect);
    final metrics = path.computeMetrics();
    for (final m in metrics) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(
          m.extractPath(d, math.min(d + dashLen, m.length)),
          paint,
        );
        d += dashLen + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Step label ────────────────────────────────────────────────────────────────

class _StepLabel extends StatelessWidget {
  final String number;
  final String title;
  const _StepLabel({required this.number, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(number,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                )),
          ),
        ),
        const SizedBox(width: 10),
        Text(title,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
              letterSpacing: -0.3,
            )),
      ],
    );
  }
}

// ── Green badge ───────────────────────────────────────────────────────────────

class _GreenBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  const _GreenBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0D2015),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.3), width: 0.5),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary,
                )),
          ),
        ],
      ),
    );
  }
}
