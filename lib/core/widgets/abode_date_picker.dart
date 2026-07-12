import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// ─── Public API ───────────────────────────────────────────────────────────────

Future<DateTime?> showAbodeDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AbodeDatePickerSheet(
      initial: initialDate,
      firstDate: firstDate ?? DateTime(2000),
      lastDate: lastDate ?? DateTime(2050),
    ),
  );
}

Future<TimeOfDay?> showAbodeTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AbodeTimePickerSheet(initial: initialTime),
  );
}

// ─── Date picker sheet ────────────────────────────────────────────────────────

class _AbodeDatePickerSheet extends StatefulWidget {
  final DateTime initial;
  final DateTime firstDate;
  final DateTime lastDate;
  const _AbodeDatePickerSheet({
    required this.initial,
    required this.firstDate,
    required this.lastDate,
  });
  @override
  State<_AbodeDatePickerSheet> createState() => _AbodeDatePickerSheetState();
}

class _AbodeDatePickerSheetState extends State<_AbodeDatePickerSheet> {
  late DateTime _selected;
  late DateTime _viewing; // month being shown

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
    _viewing  = DateTime(widget.initial.year, widget.initial.month);
  }

  static const _dayLabels = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];
  static const _monthNames = [
    'January','February','March','April','May','June',
    'July','August','September','October','November','December',
  ];

  void _prevMonth() {
    setState(() {
      _viewing = DateTime(_viewing.year, _viewing.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _viewing = DateTime(_viewing.year, _viewing.month + 1);
    });
  }

  bool _canGoPrev() {
    final prev = DateTime(_viewing.year, _viewing.month - 1);
    return !prev.isBefore(DateTime(widget.firstDate.year, widget.firstDate.month));
  }

  bool _canGoNext() {
    final next = DateTime(_viewing.year, _viewing.month + 1);
    return !next.isAfter(DateTime(widget.lastDate.year, widget.lastDate.month));
  }

  List<_DayCell> _buildDays() {
    final firstOfMonth = DateTime(_viewing.year, _viewing.month, 1);
    final lastOfMonth  = DateTime(_viewing.year, _viewing.month + 1, 0);
    final startPad = firstOfMonth.weekday % 7; // Sunday = 0
    final cells = <_DayCell>[];

    // Padding from previous month
    for (int i = 0; i < startPad; i++) {
      final d = firstOfMonth.subtract(Duration(days: startPad - i));
      cells.add(_DayCell(date: d, inMonth: false));
    }

    // Days of month
    for (int d = 1; d <= lastOfMonth.day; d++) {
      cells.add(_DayCell(date: DateTime(_viewing.year, _viewing.month, d), inMonth: true));
    }

    // Pad to complete last row
    while (cells.length % 7 != 0) {
      cells.add(_DayCell(date: cells.last.date.add(const Duration(days: 1)), inMonth: false));
    }

    return cells;
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final today = DateTime.now();
    final cells = _buildDays();
    final accent = p.purple;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [

          // ── Handle ──
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(2)),
            ),
          ),

          // ── Month / year nav ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(children: [
              _NavBtn(
                icon: Icons.chevron_left_rounded,
                enabled: _canGoPrev(),
                onTap: _prevMonth,
                p: p,
              ),
              Expanded(child: Center(child: Text(
                '${_monthNames[_viewing.month - 1]} ${_viewing.year}',
                style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -0.3),
              ))),
              _NavBtn(
                icon: Icons.chevron_right_rounded,
                enabled: _canGoNext(),
                onTap: _nextMonth,
                p: p,
              ),
            ]),
          ),

          // ── Day-of-week headers ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: _dayLabels.map((l) => Expanded(child: Center(child: Text(
              l,
              style: TextStyle(color: p.muted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.3),
            )))).toList()),
          ),
          const SizedBox(height: 8),

          // ── Day grid ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.05,
              children: cells.map((cell) {
                final isSel  = cell.inMonth &&
                    cell.date.year == _selected.year &&
                    cell.date.month == _selected.month &&
                    cell.date.day == _selected.day;
                final isToday = cell.date.year == today.year &&
                    cell.date.month == today.month &&
                    cell.date.day == today.day;
                final inRange = !cell.date.isBefore(widget.firstDate) &&
                    !cell.date.isAfter(widget.lastDate);
                final tappable = cell.inMonth && inRange;

                Color textColor;
                if (isSel)         textColor = Colors.white;
                else if (!cell.inMonth || !inRange) textColor = p.muted.withValues(alpha: 0.4);
                else if (isToday)  textColor = accent;
                else               textColor = p.text;

                return GestureDetector(
                  onTap: tappable ? () => setState(() => _selected = cell.date) : null,
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: isSel ? accent : Colors.transparent,
                      shape: BoxShape.circle,
                      border: isToday && !isSel
                          ? Border.all(color: accent.withValues(alpha: 0.5), width: 1.5)
                          : null,
                    ),
                    child: Center(child: Text(
                      '${cell.date.day}',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 13,
                        fontWeight: isSel || isToday ? FontWeight.w700 : FontWeight.w400,
                      ),
                    )),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 12),
          Divider(height: 1, color: p.border.withValues(alpha: 0.5)),

          // ── Actions ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Row(children: [
              Expanded(child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border)),
                  child: Center(child: Text('Cancel',
                    style: TextStyle(color: p.sub, fontSize: 14, fontWeight: FontWeight.w600))),
                ),
              )),
              const SizedBox(width: 10),
              Expanded(child: GestureDetector(
                onTap: () => Navigator.pop(context, _selected),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 2))]),
                  child: const Center(child: Text('Confirm',
                    style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600))),
                ),
              )),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _DayCell {
  final DateTime date;
  final bool inMonth;
  const _DayCell({required this.date, required this.inMonth});
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  final AbodePalette p;
  const _NavBtn({required this.icon, required this.enabled, required this.onTap, required this.p});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border)),
        child: Icon(icon, size: 20, color: enabled ? p.text : p.muted.withValues(alpha: 0.4)),
      ),
    );
  }
}

// ─── Time picker sheet ────────────────────────────────────────────────────────

class _AbodeTimePickerSheet extends StatefulWidget {
  final TimeOfDay initial;
  const _AbodeTimePickerSheet({required this.initial});
  @override
  State<_AbodeTimePickerSheet> createState() => _AbodeTimePickerSheetState();
}

class _AbodeTimePickerSheetState extends State<_AbodeTimePickerSheet> {
  late int _hour;
  late int _minute;
  late bool _isAm;

  late FixedExtentScrollController _hourCtrl;
  late FixedExtentScrollController _minuteCtrl;
  late FixedExtentScrollController _amPmCtrl;

  @override
  void initState() {
    super.initState();
    final h12 = widget.initial.hour % 12 == 0 ? 12 : widget.initial.hour % 12;
    _hour   = h12;
    _minute = widget.initial.minute;
    _isAm   = widget.initial.hour < 12;

    _hourCtrl   = FixedExtentScrollController(initialItem: h12 - 1);
    _minuteCtrl = FixedExtentScrollController(initialItem: _minute);
    _amPmCtrl   = FixedExtentScrollController(initialItem: _isAm ? 0 : 1);
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    _amPmCtrl.dispose();
    super.dispose();
  }

  TimeOfDay get _result {
    int hour = _hour;
    if (_isAm && hour == 12) hour = 0;
    if (!_isAm && hour != 12) hour += 12;
    return TimeOfDay(hour: hour, minute: _minute);
  }

  @override
  Widget build(BuildContext context) {
    final p = AbodePalette.of(context);
    final accent = p.purple;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(20)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [

          // Handle
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(2))),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Text('Select Time',
              style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
          ),

          // Drum roller
          SizedBox(
            height: 200,
            child: Stack(children: [
              // Highlight band
              Center(child: Container(
                height: 44,
                margin: const EdgeInsets.symmetric(horizontal: 40),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accent.withValues(alpha: 0.25))),
              )),

              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                // Hours 1–12
                SizedBox(width: 80, child: ListWheelScrollView.useDelegate(
                  controller: _hourCtrl,
                  itemExtent: 44,
                  perspective: 0.003,
                  diameterRatio: 1.8,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) => setState(() => _hour = i + 1),
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 12,
                    builder: (_, i) => _DrumItem(
                      label: '${i + 1}'.padLeft(2, '0'),
                      selected: _hour == i + 1,
                      p: p, accent: accent),
                  ),
                )),

                // Separator
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(':', style: TextStyle(color: p.text, fontSize: 28, fontWeight: FontWeight.w700))),

                // Minutes 0–59
                SizedBox(width: 80, child: ListWheelScrollView.useDelegate(
                  controller: _minuteCtrl,
                  itemExtent: 44,
                  perspective: 0.003,
                  diameterRatio: 1.8,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) => setState(() => _minute = i),
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 60,
                    builder: (_, i) => _DrumItem(
                      label: '$i'.padLeft(2, '0'),
                      selected: _minute == i,
                      p: p, accent: accent),
                  ),
                )),

                // AM/PM
                SizedBox(width: 70, child: ListWheelScrollView.useDelegate(
                  controller: _amPmCtrl,
                  itemExtent: 44,
                  perspective: 0.003,
                  diameterRatio: 1.8,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) => setState(() => _isAm = i == 0),
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 2,
                    builder: (_, i) => _DrumItem(
                      label: i == 0 ? 'AM' : 'PM',
                      selected: (i == 0) == _isAm,
                      p: p, accent: accent),
                  ),
                )),
              ]),
            ]),
          ),

          const SizedBox(height: 12),
          Divider(height: 1, color: p.border.withValues(alpha: 0.5)),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Row(children: [
              Expanded(child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border)),
                  child: Center(child: Text('Cancel',
                    style: TextStyle(color: p.sub, fontSize: 14, fontWeight: FontWeight.w600))),
                ),
              )),
              const SizedBox(width: 10),
              Expanded(child: GestureDetector(
                onTap: () => Navigator.pop(context, _result),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 2))]),
                  child: const Center(child: Text('Confirm',
                    style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600))),
                ),
              )),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _DrumItem extends StatelessWidget {
  final String label;
  final bool selected;
  final AbodePalette p;
  final Color accent;
  const _DrumItem({required this.label, required this.selected, required this.p, required this.accent});

  @override
  Widget build(BuildContext context) => Center(child: Text(
    label,
    style: TextStyle(
      color: selected ? accent : p.sub,
      fontSize: selected ? 22 : 18,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
    ),
  ));
}
