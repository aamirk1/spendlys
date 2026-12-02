import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/utils/colors.dart';
import 'package:spendly/widgets/animated_calendar_picker.dart';

class EntryDateSelector extends StatelessWidget {
  final String label;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;
  final Color accentColor;
  final DateTime? firstDate;
  final DateTime? lastDate;

  const EntryDateSelector({
    super.key,
    this.label = 'Date',
    required this.selectedDate,
    required this.onDateChanged,
    this.accentColor = AppColors.primary,
    this.firstDate,
    this.lastDate,
  });

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final isToday = _isSameDay(selectedDate, today);
    final isYesterday = _isSameDay(selectedDate, yesterday);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDark ? Colors.white60 : Colors.grey.shade500,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _quickChip(
              label: 'Today',
              selected: isToday,
              isDark: isDark,
              onTap: () => onDateChanged(DateTime(
                today.year,
                today.month,
                today.day,
                now.hour,
                now.minute,
              )),
            ),
            const SizedBox(width: 8),
            _quickChip(
              label: 'Yesterday',
              selected: isYesterday,
              isDark: isDark,
              onTap: () => onDateChanged(DateTime(
                yesterday.year,
                yesterday.month,
                yesterday.day,
                now.hour,
                now.minute,
              )),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PressableScale(
                onTap: () async {
                  final picked = await AnimatedCalendarPicker.showSingleDate(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: firstDate ?? DateTime(2015),
                    lastDate: lastDate ?? DateTime(2035),
                    title: 'Select $label',
                    accentColor: accentColor,
                  );
                  if (picked != null) {
                    onDateChanged(DateTime(
                      picked.year,
                      picked.month,
                      picked.day,
                      selectedDate.hour,
                      selectedDate.minute,
                    ));
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: (!isToday && !isYesterday)
                        ? accentColor.withOpacity(isDark ? 0.2 : 0.1)
                        : (isDark
                            ? Colors.white.withOpacity(0.05)
                            : const Color(0xFFF8F9FD)),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (!isToday && !isYesterday)
                          ? accentColor
                          : (isDark
                              ? Colors.white.withOpacity(0.1)
                              : Colors.grey.shade200),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_month_rounded,
                        size: 16,
                        color: accentColor,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          DateFormat('dd MMM yyyy').format(selectedDate),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: (!isToday && !isYesterday)
                                ? accentColor
                                : (isDark
                                    ? Colors.white
                                    : Colors.grey.shade800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _quickChip({
    required String label,
    required bool selected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? accentColor
              : (isDark
                  ? Colors.white.withOpacity(0.05)
                  : const Color(0xFFF8F9FD)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? accentColor
                : (isDark
                    ? Colors.white.withOpacity(0.1)
                    : Colors.grey.shade200),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected
                ? Colors.white
                : (isDark ? Colors.white70 : Colors.grey.shade700),
          ),
        ),
      ),
    );
  }
}
