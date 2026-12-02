import 'dart:math' as math;
import 'package:get_storage/get_storage.dart';

class CategoryUsageHelper {
  static final GetStorage _box = GetStorage();

  static String _scopedKey(String baseKey, String? userId) {
    return (userId != null && userId.isNotEmpty)
        ? '${baseKey}_$userId'
        : baseKey;
  }

  /// Combines historical transaction frequency with stored usage counts so
  /// each user's most-used categories always rise to the top.
  static Map<String, int> getUsageCounts({
    required String baseStorageKey,
    String? userId,
    required List<Map<String, dynamic>> transactions,
  }) {
    final counts = <String, int>{};

    for (final tx in transactions) {
      final cat = tx['category']?.toString().trim() ?? '';
      if (cat.isNotEmpty) {
        counts[cat] = (counts[cat] ?? 0) + 1;
      }
    }

    final storedRaw = _box.read(_scopedKey(baseStorageKey, userId));
    if (storedRaw is Map) {
      storedRaw.forEach((key, value) {
        final name = key.toString().trim();
        final storedCount = (value as num?)?.toInt() ?? 0;
        if (name.isNotEmpty && storedCount > 0) {
          counts[name] = math.max(counts[name] ?? 0, storedCount);
        }
      });
    }

    return counts;
  }

  /// Records a new category usage immediately (even before a server refresh).
  static void recordUsage({
    required String baseStorageKey,
    String? userId,
    required String category,
    required List<Map<String, dynamic>> transactions,
  }) {
    final clean = category.trim();
    if (clean.isEmpty) return;

    final current = getUsageCounts(
      baseStorageKey: baseStorageKey,
      userId: userId,
      transactions: transactions,
    );
    current[clean] = (current[clean] ?? 0) + 1;
    _box.write(_scopedKey(baseStorageKey, userId), current);
  }

  /// Returns a sorted copy of [categories] ordered by descending usage count,
  /// preserving original order for categories with equal counts.
  static List<Map<String, dynamic>> sortByUsage({
    required List<Map<String, dynamic>> categories,
    required Map<String, int> counts,
  }) {
    final indexed = categories.asMap().entries.toList();
    indexed.sort((a, b) {
      final nameA = a.value['name']?.toString() ?? '';
      final nameB = b.value['name']?.toString() ?? '';
      final countA = counts[nameA] ?? 0;
      final countB = counts[nameB] ?? 0;
      final cmp = countB.compareTo(countA);
      if (cmp != 0) return cmp;
      return a.key.compareTo(b.key);
    });
    return indexed.map((e) => e.value).toList();
  }
}
