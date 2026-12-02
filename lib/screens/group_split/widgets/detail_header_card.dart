import 'package:flutter/material.dart';
import 'package:spendly/utils/colors.dart';

class DetailHeaderCard extends StatelessWidget {
  final String title;
  final String formattedDate;
  final String splitType;
  final String? heroTag;

  const DetailHeaderCard({
    required this.title,
    required this.formattedDate,
    required this.splitType,
    this.heroTag,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color chipColor;
    Color textColor;
    String typeLabel;
    IconData typeIcon;

    if (splitType == 'equal') {
      chipColor = Colors.blue.withOpacity(isDark ? 0.18 : 0.1);
      textColor = isDark ? Colors.blue.shade300 : Colors.blue.shade700;
      typeLabel = 'Equally';
      typeIcon = Icons.pie_chart_rounded;
    } else if (splitType == 'percentage') {
      chipColor = Colors.purple.withOpacity(isDark ? 0.18 : 0.1);
      textColor = isDark ? Colors.purple.shade300 : Colors.purple.shade700;
      typeLabel = 'Percentage';
      typeIcon = Icons.percent_rounded;
    } else {
      chipColor = Colors.orange.withOpacity(isDark ? 0.18 : 0.1);
      textColor = isDark ? Colors.orange.shade300 : Colors.orange.shade700;
      typeLabel = 'Custom';
      typeIcon = Icons.dashboard_customize_rounded;
    }

    final iconBox = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(isDark ? 0.28 : 0.16),
            AppColors.secondary.withOpacity(isDark ? 0.2 : 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(
        Icons.receipt_long_rounded,
        color: AppColors.primary,
        size: 28,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.18 : 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heroTag != null
              ? Hero(tag: heroTag!, child: iconBox)
              : iconBox,
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: theme.textTheme.titleMedium?.color ??
                        AppColors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 13,
                      color: isDark ? Colors.white54 : Colors.grey.shade500,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formattedDate,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark ? Colors.white60 : Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: chipColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(typeIcon, size: 12, color: textColor),
                      const SizedBox(width: 4),
                      Text(
                        typeLabel,
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
