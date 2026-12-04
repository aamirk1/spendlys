import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';

class DynamicCategorySelector extends StatelessWidget {
  final List<Map<String, dynamic>> sortedCategories;
  final Map<String, int> usageCounts;
  final String selectedCategory;
  final ValueChanged<String> onSelected;
  final Color accentColor;
  final String pickerTitle;

  const DynamicCategorySelector({
    super.key,
    required this.sortedCategories,
    required this.usageCounts,
    required this.selectedCategory,
    required this.onSelected,
    required this.accentColor,
    required this.pickerTitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    Map<String, dynamic> selectedData = const <String, dynamic>{};
    for (final cat in sortedCategories) {
      if (cat['name'] == selectedCategory) {
        selectedData = cat;
        break;
      }
    }

    final quickTop = sortedCategories.take(5).toList();
    final hasUsageHistory = usageCounts.values.any((c) => c > 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (quickTop.isNotEmpty) ...[
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: quickTop.length,
              itemBuilder: (context, index) {
                final cat = quickTop[index];
                final name = cat['name']?.toString() ?? '';
                final count = usageCounts[name] ?? 0;
                final isSelected = selectedCategory == name;
                final catColor = (cat['color'] as Color?) ?? accentColor;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: PressableScale(
                    onTap: () => onSelected(name),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? accentColor
                            : catColor.withOpacity(isDark ? 0.16 : 0.09),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected
                              ? accentColor
                              : catColor.withOpacity(0.28),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            cat['icon'] as IconData? ?? Icons.category_rounded,
                            size: 14,
                            color: isSelected ? Colors.white : catColor,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            name,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark
                                      ? Colors.white
                                      : Colors.grey.shade800),
                            ),
                          ),
                          if (hasUsageHistory && index == 0 && count > 0) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white.withOpacity(0.24)
                                    : accentColor.withOpacity(0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Top',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      isSelected ? Colors.white : accentColor,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
        ],
        GestureDetector(
          onTap: () => _showPicker(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.dividerColor.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? Colors.white.withOpacity(0.08)
                    : Colors.grey.shade100,
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: (selectedData['color'] as Color?) ??
                      Colors.grey.shade400,
                  radius: 12,
                  child: Icon(
                    (selectedData['icon'] as IconData?) ??
                        Icons.category_outlined,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    selectedCategory.isEmpty ? pickerTitle : selectedCategory,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selectedCategory.isEmpty
                          ? theme.textTheme.bodySmall?.color?.withOpacity(0.5)
                          : theme.textTheme.bodyLarge?.color,
                      fontSize: 15,
                    ),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded,
                    color: Colors.grey, size: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showPicker(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Get.bottomSheet(
      Container(
        height: MediaQuery.of(context).size.height * 0.58,
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Column(
                children: [
                  Text(
                    pickerTitle,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.titleLarge?.color,
                    ),
                  ),
                  if (usageCounts.values.any((c) => c > 0)) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Sorted by your most-used categories first',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? Colors.white54 : Colors.grey.shade500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.98,
                ),
                itemCount: sortedCategories.length,
                itemBuilder: (context, index) {
                  final category = sortedCategories[index];
                  final name = category['name']?.toString() ?? '';
                  final count = usageCounts[name] ?? 0;
                  final isSelected = selectedCategory == name;
                  final color = (category['color'] as Color?) ?? accentColor;

                  return GestureDetector(
                    onTap: () {
                      onSelected(name);
                      Get.back();
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color:
                                    isSelected ? color : color.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                category['icon'] as IconData? ??
                                    Icons.category_rounded,
                                color: isSelected ? Colors.white : color,
                                size: 22,
                              ),
                            ),
                            if (count > 0)
                              Positioned(
                                right: -6,
                                top: -4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: accentColor,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${count}x',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected
                                ? accentColor
                                : theme.textTheme.bodyLarge?.color,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
