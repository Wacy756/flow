import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// Abode brand colours as PDF colours
const _kNavy   = PdfColor.fromInt(0xFF0F172A);
const _kGreen  = PdfColor.fromInt(0xFF22C55E);
const _kAmber  = PdfColor.fromInt(0xFFF59E0B);
const _kRed    = PdfColor.fromInt(0xFFEF4444);
const _kGrey   = PdfColor.fromInt(0xFF64748B);
const _kBorder = PdfColor.fromInt(0xFFE2E8F0);
const _kBg     = PdfColor.fromInt(0xFFF8FAFC);

final _dateFmt = DateFormat('d MMMM yyyy');

class PdfService {
  PdfService._();

  // ── Section 13 Rent Increase Notice ───────────────────────────────────────
  static Future<Uint8List> section13Notice({
    required String tenantName,
    required String tenantAddress,
    required String landlordName,
    required String propertyAddress,
    required double currentRent,
    required double proposedRent,
    required DateTime effectiveDate,
    required DateTime noticeDate,
    String? notes,
  }) async {
    final doc = pw.Document();
    final font       = await PdfGoogleFonts.interRegular();
    final fontBold   = await PdfGoogleFonts.interBold();
    final fontSemi   = await PdfGoogleFonts.interMedium();
    final fmt        = NumberFormat.currency(symbol: '£', decimalDigits: 0);
    final increase   = proposedRent - currentRent;
    final increasePct = (increase / currentRent * 100).toStringAsFixed(1);

    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(48),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _header(fontBold, fontSemi, 'Section 13 Notice', 'Rent Increase Notice', _kGreen),
          pw.SizedBox(height: 24),

          _infoBox(fontSemi, font,
            'This notice is served under Section 13 of the Housing Act 1988 (as amended by the '
            'Renters\' Rights Act 2025). Rent may only be increased once in any 12-month period '
            'and requires a minimum of 2 months\' written notice. The tenant may challenge this '
            'increase at the First-tier Tribunal (Property Chamber) if they believe it exceeds '
            'the market rent.',
            color: PdfColor.fromInt(0xFFEFF6FF),
            border: PdfColor.fromInt(0xFF3B82F6),
          ),
          pw.SizedBox(height: 20),

          _sectionTitle('Notice Details', fontBold),
          pw.SizedBox(height: 10),
          _twoCol([
            _field('Date of Notice', _dateFmt.format(noticeDate), fontSemi, font),
            _field('Effective Date', _dateFmt.format(effectiveDate), fontSemi, font),
            _field('Landlord', landlordName, fontSemi, font),
            _field('Tenant', tenantName, fontSemi, font),
            _field('Property', propertyAddress, fontSemi, font),
            _field('Notice Period', '2 months minimum', fontSemi, font),
          ]),
          pw.SizedBox(height: 20),

          _sectionTitle('Rent Change', fontBold),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFF0FDF4),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              border: pw.Border.all(color: _kGreen, width: 0.5),
            ),
            child: pw.Row(children: [
              _rentBlock('Current Rent', fmt.format(currentRent) + '/mo', fontBold, font),
              pw.SizedBox(width: 24),
              pw.Text('→', style: pw.TextStyle(font: fontBold, fontSize: 18, color: _kGrey)),
              pw.SizedBox(width: 24),
              _rentBlock('Proposed Rent', fmt.format(proposedRent) + '/mo', fontBold, font, highlight: true),
              pw.Spacer(),
              _rentBlock('Increase', '+${fmt.format(increase)}/mo ($increasePct%)', fontBold, font, color: _kGreen),
            ]),
          ),
          pw.SizedBox(height: 20),

          if (notes != null && notes.isNotEmpty) ...[
            _sectionTitle('Additional Notes', fontBold),
            pw.SizedBox(height: 8),
            pw.Text(notes, style: pw.TextStyle(font: font, fontSize: 10, color: _kGrey, lineSpacing: 4)),
            pw.SizedBox(height: 20),
          ],

          _sectionTitle('Tenant Rights', fontBold),
          pw.SizedBox(height: 8),
          _infoBox(fontSemi, font,
            'You have the right to challenge this rent increase at the First-tier Tribunal '
            '(Property Chamber) before the effective date if you believe it does not reflect '
            'the open market rent for comparable properties in the area. Applying to the '
            'tribunal does not mean you have to leave the property.',
            color: PdfColor.fromInt(0xFFFFFBEB),
            border: _kAmber,
          ),
          pw.SizedBox(height: 20),

          pw.Spacer(),
          _signatureBlock(landlordName, tenantAddress, fontBold, fontSemi, font, noticeDate),
          pw.SizedBox(height: 16),
          _footer(font),
        ],
      ),
    ));

    return doc.save();
  }

  // ── Section 8 Notice ──────────────────────────────────────────────────────
  static Future<Uint8List> section8Notice({
    required String tenantName,
    required String landlordName,
    required String propertyAddress,
    required String groundNumber,
    required String groundDescription,
    required String groundType,
    required DateTime noticeDate,
    required DateTime courtDate,
    String? arrearsAmount,
    String? notes,
  }) async {
    final doc = pw.Document();
    final font     = await PdfGoogleFonts.interRegular();
    final fontBold = await PdfGoogleFonts.interBold();
    final fontSemi = await PdfGoogleFonts.interMedium();
    final isMandatory = groundType == 'mandatory';

    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(48),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _header(fontBold, fontSemi, 'Section 8 Notice', 'Notice Seeking Possession', _kAmber),
          pw.SizedBox(height: 24),

          _infoBox(fontSemi, font,
            'This notice is served under Section 8 of the Housing Act 1988. Section 21 '
            '(no-fault eviction) has been abolished under the Renters\' Rights Act 2025. '
            'Possession can only be sought on valid statutory grounds.',
            color: PdfColor.fromInt(0xFFFEF2F2),
            border: _kRed,
          ),
          pw.SizedBox(height: 20),

          _sectionTitle('Notice Details', fontBold),
          pw.SizedBox(height: 10),
          _twoCol([
            _field('Date of Notice', _dateFmt.format(noticeDate), fontSemi, font),
            _field('Earliest Court Date', _dateFmt.format(courtDate), fontSemi, font),
            _field('Landlord / Agent', landlordName, fontSemi, font),
            _field('Tenant(s)', tenantName, fontSemi, font),
            _field('Property Address', propertyAddress, fontSemi, font),
            _field('Notice Type', isMandatory ? 'Mandatory Ground' : 'Discretionary Ground', fontSemi, font),
          ]),
          pw.SizedBox(height: 20),

          _sectionTitle('Ground for Possession', fontBold),
          pw.SizedBox(height: 10),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: isMandatory
                  ? PdfColor.fromInt(0xFFFEF2F2)
                  : PdfColor.fromInt(0xFFFFFBEB),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              border: pw.Border.all(color: isMandatory ? _kRed : _kAmber, width: 0.5),
            ),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Row(children: [
                pw.Text('Ground $groundNumber', style: pw.TextStyle(font: fontBold, fontSize: 13)),
                pw.SizedBox(width: 10),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: pw.BoxDecoration(
                    color: isMandatory ? _kRed : _kAmber,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                  ),
                  child: pw.Text(
                    isMandatory ? 'MANDATORY' : 'DISCRETIONARY',
                    style: pw.TextStyle(font: fontBold, fontSize: 8, color: PdfColors.white)),
                ),
              ]),
              pw.SizedBox(height: 6),
              pw.Text(groundDescription,
                style: pw.TextStyle(font: font, fontSize: 10, color: _kGrey, lineSpacing: 3)),
              if (arrearsAmount != null) ...[
                pw.SizedBox(height: 8),
                pw.Text('Arrears amount: $arrearsAmount',
                  style: pw.TextStyle(font: fontBold, fontSize: 11, color: _kRed)),
              ],
            ]),
          ),
          pw.SizedBox(height: 20),

          if (notes != null && notes.isNotEmpty) ...[
            _sectionTitle('Supporting Notes', fontBold),
            pw.SizedBox(height: 8),
            pw.Text(notes, style: pw.TextStyle(font: font, fontSize: 10, color: _kGrey, lineSpacing: 4)),
            pw.SizedBox(height: 20),
          ],

          _infoBox(fontSemi, font,
            'Serving this notice does not end the tenancy. If the tenant does not vacate by the '
            'court date, the landlord must apply to the county court for a possession order. '
            'Incorrectly served notices may be invalid — seek legal advice if in doubt.',
            color: PdfColor.fromInt(0xFFFFFBEB),
            border: _kAmber,
          ),
          pw.SizedBox(height: 20),

          pw.Spacer(),
          _signatureBlock(landlordName, propertyAddress, fontBold, fontSemi, font, noticeDate),
          pw.SizedBox(height: 16),
          _footer(font),
        ],
      ),
    ));

    return doc.save();
  }

  // ── Share / print helper ──────────────────────────────────────────────────
  // ── Inspection / Inventory Report ─────────────────────────────────────────
  static Future<Uint8List> inspectionReport({
    required String propertyAddress,
    required String tenantName,
    required String inspectionType,        // 'Check-in' | 'Check-out' | 'Routine'
    required DateTime date,
    required String overallCleanliness,
    required List<Map<String, dynamic>> rooms,
    required String meters,
    required String keys,
    required String safety,
    String? notes,
  }) async {
    final doc      = pw.Document();
    final font     = await PdfGoogleFonts.interRegular();
    final fontBold = await PdfGoogleFonts.interBold();
    final fontSemi = await PdfGoogleFonts.interMedium();

    pw.Widget roomCard(Map<String, dynamic> r) {
      final appliances = (r['appliances'] as List?) ?? const [];
      final photos     = (r['photoCount'] as int?) ?? 0;
      final roomNotes  = r['notes']?.toString() ?? '';
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 10),
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: _kBg,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          border: pw.Border.all(color: _kBorder, width: 0.5),
        ),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Row(children: [
            pw.Expanded(child: pw.Text(r['name']?.toString() ?? 'Room',
                style: pw.TextStyle(font: fontBold, fontSize: 12, color: _kNavy))),
            pw.Text('${r['condition'] ?? ''} · ${r['cleanliness'] ?? ''}',
                style: pw.TextStyle(font: fontSemi, fontSize: 9, color: _kGrey)),
          ]),
          if (roomNotes.isNotEmpty) ...[
            pw.SizedBox(height: 5),
            pw.Text(roomNotes,
                style: pw.TextStyle(font: font, fontSize: 9.5, color: _kNavy, lineSpacing: 2)),
          ],
          if (appliances.isNotEmpty) ...[
            pw.SizedBox(height: 6),
            ...appliances.map((a) {
              final m = a as Map;
              final working = m['working'] == true;
              final aNotes = m['notes']?.toString() ?? '';
              return pw.Text(
                '• ${m['name']}: ${working ? 'Working' : 'Not working'}'
                '${aNotes.isEmpty ? '' : ' — $aNotes'}',
                style: pw.TextStyle(font: font, fontSize: 9, color: working ? _kGrey : _kRed));
            }),
          ],
          if (photos > 0) ...[
            pw.SizedBox(height: 5),
            pw.Text('$photos photo${photos == 1 ? '' : 's'} attached in app',
                style: pw.TextStyle(font: font, fontSize: 8, color: _kGrey)),
          ],
        ]),
      );
    }

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(48),
      build: (ctx) => [
        _header(fontBold, fontSemi, '$inspectionType Report', 'Inventory & condition record', _kGreen),
        pw.SizedBox(height: 20),
        _twoCol([
          _field('Property', propertyAddress, fontSemi, font),
          _field('Tenant', tenantName, fontSemi, font),
          _field('Inspection type', inspectionType, fontSemi, font),
          _field('Date', _dateFmt.format(date), fontSemi, font),
          _field('Overall cleanliness', overallCleanliness, fontSemi, font),
          _field('Rooms inspected', '${rooms.length}', fontSemi, font),
        ]),
        pw.SizedBox(height: 8),
        _sectionTitle('Rooms', fontBold),
        pw.SizedBox(height: 8),
        if (rooms.isEmpty)
          pw.Text('No rooms recorded.', style: pw.TextStyle(font: font, fontSize: 9.5, color: _kGrey)),
        ...rooms.map(roomCard),
        pw.SizedBox(height: 6),
        _sectionTitle('Meters, keys & safety', fontBold),
        pw.SizedBox(height: 8),
        if (meters.isNotEmpty) _field('Meter readings', meters, fontSemi, font),
        _field('Keys handed over', keys, fontSemi, font),
        _field('Safety checks', safety, fontSemi, font),
        if ((notes ?? '').isNotEmpty) ...[
          pw.SizedBox(height: 6),
          _sectionTitle('Additional notes', fontBold),
          pw.SizedBox(height: 8),
          _infoBox(fontSemi, font, notes!, color: _kBg, border: _kBorder),
        ],
        pw.SizedBox(height: 20),
        _footer(font),
      ],
    ));

    return doc.save();
  }

  static Future<void> shareOrPrint(Uint8List bytes, String filename) async {
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  static pw.Widget _header(
    pw.Font bold, pw.Font semi, String title, String subtitle, PdfColor accent) {
    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Container(
        width: 4, height: 52,
        decoration: pw.BoxDecoration(
          color: accent,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
        ),
      ),
      pw.SizedBox(width: 14),
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('ABODE', style: pw.TextStyle(font: bold, fontSize: 11, color: _kGrey, letterSpacing: 2)),
        pw.SizedBox(height: 4),
        pw.Text(title, style: pw.TextStyle(font: bold, fontSize: 22, color: _kNavy)),
        pw.Text(subtitle, style: pw.TextStyle(font: semi, fontSize: 12, color: _kGrey)),
      ]),
      pw.Spacer(),
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
        pw.Text('Legal Notice', style: pw.TextStyle(font: semi, fontSize: 10, color: _kGrey)),
        pw.Text('England & Wales', style: pw.TextStyle(font: semi, fontSize: 9, color: _kGrey)),
      ]),
    ]);
  }

  static pw.Widget _sectionTitle(String title, pw.Font bold) =>
    pw.Text(title.toUpperCase(),
      style: pw.TextStyle(font: bold, fontSize: 9, color: _kGrey, letterSpacing: 1.2));

  static pw.Widget _infoBox(pw.Font semi, pw.Font regular, String text,
      {required PdfColor color, required PdfColor border}) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: color,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        border: pw.Border.all(color: border, width: 0.5),
      ),
      child: pw.Text(text,
        style: pw.TextStyle(font: regular, fontSize: 9.5, color: _kNavy, lineSpacing: 3)),
    );
  }

  static pw.Widget _field(String label, String value, pw.Font semi, pw.Font regular) {
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text(label, style: pw.TextStyle(font: semi, fontSize: 8, color: _kGrey, letterSpacing: 0.5)),
      pw.SizedBox(height: 3),
      pw.Text(value, style: pw.TextStyle(font: semi, fontSize: 10.5, color: _kNavy)),
      pw.SizedBox(height: 10),
    ]);
  }

  static pw.Widget _twoCol(List<pw.Widget> fields) {
    final left  = <pw.Widget>[];
    final right = <pw.Widget>[];
    for (var i = 0; i < fields.length; i++) {
      (i.isEven ? left : right).add(fields[i]);
    }
    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: left)),
      pw.SizedBox(width: 24),
      pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: right)),
    ]);
  }

  static pw.Widget _rentBlock(String label, String value, pw.Font bold, pw.Font regular,
      {bool highlight = false, PdfColor? color}) {
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text(label, style: pw.TextStyle(font: regular, fontSize: 8, color: _kGrey)),
      pw.SizedBox(height: 4),
      pw.Text(value, style: pw.TextStyle(
        font: bold, fontSize: 14,
        color: color ?? (highlight ? _kGreen : _kNavy))),
    ]);
  }

  static pw.Widget _signatureBlock(String name, String address,
      pw.Font bold, pw.Font semi, pw.Font regular, DateTime date) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _kBg,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        border: pw.Border.all(color: _kBorder),
      ),
      child: pw.Row(children: [
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('Signed by Landlord / Agent', style: pw.TextStyle(font: semi, fontSize: 9, color: _kGrey)),
          pw.SizedBox(height: 16),
          pw.Container(height: 1, color: _kBorder),
          pw.SizedBox(height: 4),
          pw.Text(name, style: pw.TextStyle(font: bold, fontSize: 10)),
          pw.Text(_dateFmt.format(date), style: pw.TextStyle(font: regular, fontSize: 9, color: _kGrey)),
        ])),
        pw.SizedBox(width: 32),
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('Served to', style: pw.TextStyle(font: semi, fontSize: 9, color: _kGrey)),
          pw.SizedBox(height: 4),
          pw.Text(address, style: pw.TextStyle(font: regular, fontSize: 9, color: _kNavy, lineSpacing: 3)),
        ])),
      ]),
    );
  }

  static pw.Widget _footer(pw.Font regular) {
    return pw.Text(
      'Generated by Abode · abode.property · This document is for record purposes. '
      'Always seek independent legal advice before taking possession action.',
      style: pw.TextStyle(font: regular, fontSize: 7.5, color: _kGrey),
    );
  }
}
