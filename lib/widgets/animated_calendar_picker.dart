import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/utils/colors.dart';

class AnimatedCalendarPicker {
  static Future<DateTime?> showSingleDate({
    required BuildContext context,
    required DateTime initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
    String title = 'Select Date',
    Color accentColor = AppColors.primary,
    bool showQuickChips = true,
  }) {
    final minDate = _dateOnly(firstDate ?? DateTime(2015));
    final maxDate = _dateOnly(lastDate ?? DateTime(2035));
    final clampedInitial = _clampDate(_dateOnly(initialDate), minDate, maxDate);

    return showGeneralDialog<DateTime>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, _, __) => Center(
        child: _CalendarDialog(
          isRangeMode: false,
          initialDate: clampedInitial,
          firstDate: minDate,
          lastDate: maxDate,
          title: title,
          accentColor: accentColor,
          showQuickChips: showQuickChips,
        ),
      ),
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static Future<DateTimeRange?> showDateRange({
    required BuildContext context,
    DateTimeRange? initialRange,
    DateTime? firstDate,
    DateTime? lastDate,
    String title = 'Select Date Range',
    Color accentColor = AppColors.primary,
  }) {
    final minDate = _dateOnly(firstDate ?? DateTime(2015));
    final maxDate = _dateOnly(lastDate ?? DateTime.now());
    final initialEnd = _clampDate(
      _dateOnly(initialRange?.end ?? DateTime.now()),
      minDate,
      maxDate,
    );
    final initialStart = _clampDate(
      _dateOnly(initialRange?.start ?? initialEnd),
      minDate,
      initialEnd,
    );

    return showGeneralDialog<DateTimeRange>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, _, __) => Center(
        child: _CalendarDialog(
          isRangeMode: true,
          initialDate: initialEnd,
          initialRange: initialRange != null
              ? DateTimeRange(start: initialStart, end: initialEnd)
              : null,
          firstDate: minDate,
          lastDate: maxDate,
          title: title,
          accentColor: accentColor,
          showQuickChips: true,
        ),
      ),
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime _clampDate(DateTime d, DateTime min, DateTime max) {
    if (d.isBefore(min)) return min;
    if (d.isAfter(max)) return max;
    return d;
  }
}

class _CalendarDialog extends StatefulWidget {
  final bool isRangeMode;
  final DateTime initialDate;
  final DateTimeRange? initialRange;
  final DateTime firstDate;
  final DateTime lastDate;
  final String title;
  final Color accentColor;
  final bool showQuickChips;

  const _CalendarDialog({
    required this.isRangeMode,
    required this.initialDate,
    this.initialRange,
    required this.firstDate,
    required this.lastDate,
    required this.title,
    required this.accentColor,
    required this.showQuickChips,
  });

  @override
  State<_CalendarDialog> createState() => _CalendarDialogState();
}

class _CalendarDialogState extends State<_CalendarDialog> {
  late DateTime _displayedMonth;
  late DateTime _selectedDate;
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  int _monthDirection = 1; // 1 = forward, -1 = backward
  bool _showYearPicker = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    if (widget.isRangeMode && widget.initialRange != null) {
      _rangeStart = widget.initialRange!.start;
      _rangeEnd = widget.initialRange!.end;
      _displayedMonth = DateTime(_rangeEnd!.year, _rangeEnd!.month);
    } else {
      _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month);
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isWithinBounds(DateTime d) {
    return !d.isBefore(widget.firstDate) && !d.isAfter(widget.lastDate);
  }

  void _changeMonth(int delta) {
    final next = DateTime(_displayedMonth.year, _displayedMonth.month + delta);
    final minMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    final maxMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    if (next.isBefore(minMonth) || next.isAfter(maxMonth)) return;

    setState(() {
      _monthDirection = delta >= 0 ? 1 : -1;
      _displayedMonth = next;
    });
  }

  void _selectSingle(DateTime day) {
    if (!_isWithinBounds(day)) return;
    setState(() {
      _selectedDate = day;
      if (day.year != _displayedMonth.year ||
          day.month != _displayedMonth.month) {
        _monthDirection = day.isAfter(_displayedMonth) ? 1 : -1;
        _displayedMonth = DateTime(day.year, day.month);
      }
    });
  }

  void _selectRangeDay(DateTime day) {
    if (!_isWithinBounds(day)) return;
    setState(() {
      if (_rangeStart == null || (_rangeStart != null && _rangeEnd != null)) {
        _rangeStart = day;
        _rangeEnd = null;
      } else if (day.isBefore(_rangeStart!)) {
        _rangeEnd = _rangeStart;
        _rangeStart = day;
      } else {
        _rangeEnd = day;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = widget.accentColor;

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.08)
                  : Colors.grey.shade100,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.24),
                blurRadius: 30,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(accent),
              if (widget.showQuickChips && !_showYearPicker)
                _buildQuickChips(accent, isDark),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                child: _showYearPicker
                    ? _buildYearGrid(accent, isDark)
                    : _buildCalendarBody(accent, isDark),
              ),
              _buildFooter(accent, isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Color accent) {
    final headerText = widget.isRangeMode
        ? (_rangeStart != null
            ? (_rangeEnd != null
                ? '${DateFormat('dd MMM').format(_rangeStart!)} — ${DateFormat('dd MMM yyyy').format(_rangeEnd!)}'
                : '${DateFormat('dd MMM yyyy').format(_rangeStart!)} — ...')
            : 'Tap start & end date')
        : DateFormat('EEE, dd MMM yyyy').format(_selectedDate);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [accent, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  widget.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PressableScale(
                onTap: () => setState(() => _showYearPicker = !_showYearPicker),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_displayedMonth.year}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _showYearPicker
                            ? Icons.calendar_month_rounded
                            : Icons.expand_more_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Align(
              key: ValueKey(headerText),
              alignment: Alignment.centerLeft,
              child: Text(
                headerText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChips(Color accent, bool isDark) {
    final today = AnimatedCalendarPicker._dateOnly(DateTime.now());

    if (widget.isRangeMode) {
      final presets = <MapEntry<String, DateTimeRange>>[
        MapEntry(
          'Last 7 Days',
          DateTimeRange(
            start: today.subtract(const Duration(days: 6)),
            end: today,
          ),
        ),
        MapEntry(
          'This Month',
          DateTimeRange(
            start: DateTime(today.year, today.month, 1),
            end: today,
          ),
        ),
        MapEntry(
          'Last 30 Days',
          DateTimeRange(
            start: today.subtract(const Duration(days: 29)),
            end: today,
          ),
        ),
      ];

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Row(
          children: presets.map((entry) {
            final start = AnimatedCalendarPicker._clampDate(
              entry.value.start,
              widget.firstDate,
              widget.lastDate,
            );
            final end = AnimatedCalendarPicker._clampDate(
              entry.value.end,
              widget.firstDate,
              widget.lastDate,
            );
            final isActive = _rangeStart != null &&
                _rangeEnd != null &&
                _isSameDay(_rangeStart!, start) &&
                _isSameDay(_rangeEnd!, end);

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: PressableScale(
                onTap: () {
                  setState(() {
                    _rangeStart = start;
                    _rangeEnd = end;
                    _displayedMonth = DateTime(end.year, end.month);
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isActive
                        ? accent.withOpacity(0.16)
                        : (isDark
                            ? Colors.white.withOpacity(0.06)
                            : Colors.grey.shade100),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isActive ? accent : Colors.transparent,
                    ),
                  ),
                  child: Text(
                    entry.key,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isActive
                          ? accent
                          : (isDark ? Colors.white70 : Colors.grey.shade700),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    }

    final singlePresets = <MapEntry<String, DateTime>>[
      MapEntry('Today', today),
      MapEntry('Yesterday', today.subtract(const Duration(days: 1))),
      MapEntry('2 Days Ago', today.subtract(const Duration(days: 2))),
      MapEntry('1 Week Ago', today.subtract(const Duration(days: 7))),
    ].where((e) => _isWithinBounds(e.value)).toList();

    if (singlePresets.isEmpty) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: singlePresets.map((entry) {
          final isActive = _isSameDay(_selectedDate, entry.value);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: PressableScale(
              onTap: () => _selectSingle(entry.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isActive
                      ? accent.withOpacity(0.16)
                      : (isDark
                          ? Colors.white.withOpacity(0.06)
                          : Colors.grey.shade100),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isActive ? accent : Colors.transparent,
                  ),
                ),
                child: Text(
                  entry.key,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isActive
                        ? accent
                        : (isDark ? Colors.white70 : Colors.grey.shade700),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildYearGrid(Color accent, bool isDark) {
    final years = <int>[];
    for (int y = widget.lastDate.year; y >= widget.firstDate.year; y--) {
      years.add(y);
    }

    return SizedBox(
      key: const ValueKey('year_grid'),
      height: 270,
      child: GridView.builder(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: years.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 2.2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemBuilder: (context, index) {
          final year = years[index];
          final isSelected = year == _displayedMonth.year;
          return PressableScale(
            onTap: () {
              final target = DateTime(year, _displayedMonth.month);
              final minM =
                  DateTime(widget.firstDate.year, widget.firstDate.month);
              final maxM =
                  DateTime(widget.lastDate.year, widget.lastDate.month);
              final clampedMonth = target.isBefore(minM)
                  ? minM
                  : (target.isAfter(maxM) ? maxM : target);
              setState(() {
                _displayedMonth = clampedMonth;
                _showYearPicker = false;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(colors: [accent, AppColors.secondary])
                    : null,
                color: isSelected
                    ? null
                    : (isDark
                        ? Colors.white.withOpacity(0.06)
                        : Colors.grey.shade100),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                '$year',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: isSelected
                      ? Colors.white
                      : (isDark ? Colors.white : Colors.black87),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCalendarBody(Color accent, bool isDark) {
    final minMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    final maxMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    final canGoPrev = _displayedMonth.isAfter(minMonth);
    final canGoNext = _displayedMonth.isBefore(maxMonth);

    return Padding(
      key: const ValueKey('calendar_body'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PressableScale(
                onTap: canGoPrev ? () => _changeMonth(-1) : () {},
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withOpacity(0.06)
                        : Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.chevron_left_rounded,
                    size: 20,
                    color: canGoPrev
                        ? (isDark ? Colors.white : Colors.black87)
                        : Colors.grey.shade400,
                  ),
                ),
              ),
              Flexible(
                child: PressableScale(
                  onTap: () => setState(() => _showYearPicker = true),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      DateFormat('MMMM yyyy').format(_displayedMonth),
                      key: ValueKey(_displayedMonth),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                ),
              ),
              PressableScale(
                onTap: canGoNext ? () => _changeMonth(1) : () {},
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withOpacity(0.06)
                        : Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: canGoNext
                        ? (isDark ? Colors.white : Colors.black87)
                        : Colors.grey.shade400,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: const ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(0.08 * _monthDirection, 0),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: _buildMonthDaysGrid(accent, isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthDaysGrid(Color accent, bool isDark) {
    final firstDayOfMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month, 1);
    final daysInMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    // weekday: Mon=1..Sun=7 -> leading blanks with Sunday-first grid: Sun=0..Sat=6
    final leadingEmpty = firstDayOfMonth.weekday % 7;
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;
    final today = AnimatedCalendarPicker._dateOnly(DateTime.now());

    return GridView.builder(
      key: ValueKey('${_displayedMonth.year}-${_displayedMonth.month}'),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: totalCells,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 4,
        crossAxisSpacing: 2,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, index) {
        final dayNum = index - leadingEmpty + 1;
        if (dayNum < 1 || dayNum > daysInMonth) {
          return const SizedBox.shrink();
        }
        final day =
            DateTime(_displayedMonth.year, _displayedMonth.month, dayNum);
        final enabled = _isWithinBounds(day);
        final isToday = _isSameDay(day, today);

        bool isSelected = false;
        bool inRange = false;
        if (widget.isRangeMode) {
          isSelected = (_rangeStart != null && _isSameDay(day, _rangeStart!)) ||
              (_rangeEnd != null && _isSameDay(day, _rangeEnd!));
          if (_rangeStart != null && _rangeEnd != null) {
            inRange = day.isAfter(_rangeStart!) && day.isBefore(_rangeEnd!);
          }
        } else {
          isSelected = _isSameDay(day, _selectedDate);
        }

        return GestureDetector(
          onTap: enabled
              ? () => widget.isRangeMode
                  ? _selectRangeDay(day)
                  : _selectSingle(day)
              : null,
          child: Container(
            decoration: BoxDecoration(
              color: inRange ? accent.withOpacity(0.13) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(
                        colors: [accent, AppColors.secondary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                shape: BoxShape.circle,
                border: !isSelected && isToday
                    ? Border.all(color: accent, width: 1.5)
                    : null,
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: accent.withOpacity(0.32),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              alignment: Alignment.center,
              child: Text(
                '$dayNum',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected || isToday
                      ? FontWeight.bold
                      : FontWeight.w500,
                  color: !enabled
                      ? (isDark ? Colors.white24 : Colors.grey.shade300)
                      : isSelected
                          ? Colors.white
                          : (isToday
                              ? accent
                              : (isDark ? Colors.white : Colors.black87)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter(Color accent, bool isDark) {
    final canConfirm =
        !widget.isRangeMode || (_rangeStart != null && _rangeEnd != null);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: isDark ? Colors.white60 : Colors.grey.shade700,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: PressableScale(
              onTap: canConfirm
                  ? () {
                      if (widget.isRangeMode) {
                        Navigator.of(context).pop(
                          DateTimeRange(start: _rangeStart!, end: _rangeEnd!),
                        );
                      } else {
                        Navigator.of(context).pop(_selectedDate);
                      }
                    }
                  : () {},
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: canConfirm
                      ? LinearGradient(colors: [accent, AppColors.secondary])
                      : null,
                  color: canConfirm ? null : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: canConfirm
                      ? [
                          BoxShadow(
                            color: accent.withOpacity(0.28),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: const Text(
                  'Confirm Date',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
