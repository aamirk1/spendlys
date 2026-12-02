import 'package:flutter/material.dart';
import 'package:spendly/utils/colors.dart';

class DetailStatsCard extends StatelessWidget {
  final double totalAmount;
  final double collected;
  final double remaining;
  final double progress;
  final bool isCompleted;
  final int paidCount;
  final int totalMembers;

  const DetailStatsCard({
    required this.totalAmount,
    required this.collected,
    required this.remaining,
    required this.progress,
    required this.isCompleted,
    required this.paidCount,
    required this.totalMembers,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final clampedProgress = progress.clamp(0.0, 1.0);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isCompleted
              ? Colors.green.withOpacity(0.35)
              : (isDark
                  ? Colors.white.withOpacity(0.06)
                  : Colors.grey.shade100),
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
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatColumn(
                context: context,
                label: 'Total Bill',
                numericValue: totalAmount,
                color: isDark ? Colors.white : Colors.black87,
                icon: Icons.receipt_rounded,
                iconBgColor: isDark ? Colors.white10 : Colors.grey.shade100,
                iconColor: isDark ? Colors.white70 : Colors.grey.shade700,
              ),
              _buildStatColumn(
                context: context,
                label: 'Settled',
                numericValue: collected,
                color: isCompleted
                    ? Colors.green.shade600
                    : Colors.blue.shade600,
                icon: Icons.check_circle_rounded,
                iconBgColor: (isCompleted ? Colors.green : Colors.blue)
                    .withOpacity(isDark ? 0.18 : 0.1),
                iconColor: isCompleted ? Colors.green : Colors.blue,
              ),
              _buildStatColumn(
                context: context,
                label: 'Remaining',
                numericValue: remaining,
                color: isCompleted
                    ? Colors.green.shade600
                    : Colors.orange.shade600,
                icon: Icons.hourglass_empty_rounded,
                iconBgColor: (isCompleted ? Colors.green : Colors.orange)
                    .withOpacity(isDark ? 0.18 : 0.1),
                iconColor: isCompleted ? Colors.green : Colors.orange,
              ),
            ],
          ),
          const SizedBox(height: 18),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: clampedProgress),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            builder: (context, animValue, _) {
              return Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: animValue,
                      backgroundColor:
                          isDark ? Colors.white10 : Colors.grey.shade100,
                      color: isCompleted ? Colors.green : AppColors.primary,
                      minHeight: 9,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${(animValue * 100).clamp(0, 100).toStringAsFixed(0)}% Settled',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: isCompleted
                              ? Colors.green.shade600
                              : (isDark ? Colors.white : Colors.black87),
                        ),
                      ),
                      Text(
                        '$paidCount of $totalMembers settled',
                        style: TextStyle(
                          color:
                              isDark ? Colors.white60 : Colors.grey.shade600,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn({
    required BuildContext context,
    required String label,
    required double numericValue,
    required Color color,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: isDark ? Colors.white54 : Colors.grey.shade500,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: numericValue),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, val, _) {
              return Text(
                '₹${val.toStringAsFixed(0)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                  fontSize: 15,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
