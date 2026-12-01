import 'dart:convert';
import 'package:get/get.dart';
import 'package:spendly/core/services/api_service.dart';
import 'package:spendly/core/services/local_cache_service.dart';
import 'package:spendly/models/group_split_model.dart';
import 'package:spendly/services/auth_service.dart';
import 'package:spendly/utils/utils.dart';
import 'package:uuid/uuid.dart';

class GroupSplitController extends GetxController {
  var groupSplits = <GroupSplit>[].obs;
  var isLoading = false.obs;
  var isMutating = false.obs;
  var errorMsg = Rx<String?>(null);

  @override
  void onInit() {
    fetchGroupSplits();
    super.onInit();
  }

  Future<void> fetchGroupSplits({bool forceRefresh = false}) async {
    final userId = Get.find<AuthService>().currentUserId;
    if (userId == null) return;

    final cacheKey = 'GET_/group-splits/?user_id=$userId';
    final cachedData = LocalCacheService.getCache(cacheKey);
    if (!forceRefresh && cachedData != null && cachedData is List) {
      _parseAndSetGroupSplits(cachedData);
      return;
    }

    if (cachedData != null && cachedData is List) {
      _parseAndSetGroupSplits(cachedData);
    } else {
      isLoading.value = true;
    }

    try {
      final response = await ApiService.get('/group-splits/?user_id=$userId');
      if (response.statusCode == 200 || response.statusCode == 202) {
        if (response.statusCode == 200) {
          final List<dynamic> data = jsonDecode(response.body);
          _parseAndSetGroupSplits(data);
        }
      } else {
        errorMsg.value = 'Failed to fetch group splits: ${response.body}';
      }
    } catch (e) {
      errorMsg.value = 'Error fetching group splits: $e';
    } finally {
      isLoading.value = false;
    }
  }

  Future<GroupSplit?> fetchGroupSplitById(String splitId) async {
    try {
      final response =
          await ApiService.get('/group-splits/$splitId', useCache: false);
      if (response.statusCode == 200) {
        final map = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
        final updated = GroupSplit.fromMap(
          map,
          map['id']?.toString() ?? splitId,
        );
        _upsertLocalSplit(updated);
        return updated;
      }
    } catch (e) {
      errorMsg.value = 'Error refreshing group split: $e';
    }
    return null;
  }

  void _parseAndSetGroupSplits(List<dynamic> data) {
    final fetchedSplits = data.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      final id = map['id']?.toString() ?? '';
      return GroupSplit.fromMap(map, id);
    }).toList();

    fetchedSplits.sort((a, b) => b.date.compareTo(a.date));
    groupSplits.value = fetchedSplits;
    errorMsg.value = null;
  }

  void _upsertLocalSplit(GroupSplit updated) {
    final idx = groupSplits.indexWhere((s) => s.id == updated.id);
    if (idx != -1) {
      groupSplits[idx].applyFrom(updated);
      groupSplits.refresh();
    } else {
      groupSplits.insert(0, updated);
    }
  }

  GroupSplit? _parseSingleResponse(String body, String fallbackId) {
    final decoded = jsonDecode(body);
    if (decoded is Map) {
      final map = Map<String, dynamic>.from(decoded);
      return GroupSplit.fromMap(map, map['id']?.toString() ?? fallbackId);
    }
    return null;
  }

  String _extractErrorMessage(String body, String fallback) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['detail'] != null) {
        return decoded['detail'].toString();
      }
    } catch (_) {}
    return fallback;
  }

  Future<void> addGroupSplit(GroupSplit split) async {
    final userId = Get.find<AuthService>().currentUserId;
    if (userId == null) {
      Utils.showSnackbar('Error', 'User not logged in', isError: true);
      return;
    }

    isLoading.value = true;
    try {
      final uuid = const Uuid().v4();
      split.id = uuid;
      split.userId = userId;

      final body = split.toMap();
      final response =
          await ApiService.post('/group-splits/?user_id=$userId', body: body);

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 202) {
        final isOffline = response.statusCode == 202;
        if (!isOffline) {
          final created = _parseSingleResponse(response.body, uuid);
          if (created != null) {
            _upsertLocalSplit(created);
          }
        }
        Utils.showSnackbar(
          isOffline ? 'Offline' : 'Success',
          isOffline
              ? 'Group split saved offline. Will sync when online.'
              : 'Group split created successfully!',
          isError: false,
        );
        fetchGroupSplits(forceRefresh: true);
        Get.back();
      } else {
        Utils.showSnackbar(
          'Error',
          _extractErrorMessage(
              response.body, 'Failed to save group split: ${response.body}'),
          isError: true,
        );
      }
    } catch (e) {
      Utils.showSnackbar('Error', 'Error creating group split: $e',
          isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  Future<GroupSplit?> updateGroupSplit(
    GroupSplit split, {
    Map<String, dynamic>? partialBody,
    bool showSuccessToast = true,
  }) async {
    final userId = Get.find<AuthService>().currentUserId;
    if (userId == null) return null;

    isMutating.value = true;
    try {
      final body = partialBody ?? split.toMap();
      final response = await ApiService.put(
        '/group-splits/${split.id}?user_id=$userId',
        body: body,
      );

      if (response.statusCode == 200 || response.statusCode == 202) {
        final isOffline = response.statusCode == 202;
        GroupSplit? updated;
        if (!isOffline) {
          updated = _parseSingleResponse(response.body, split.id);
          if (updated != null) {
            split.applyFrom(updated);
            _upsertLocalSplit(updated);
          }
        }
        if (showSuccessToast) {
          Utils.showSnackbar(
            isOffline ? 'Offline' : 'Success',
            isOffline
                ? 'Update saved offline. Will sync when online.'
                : 'Group split updated successfully!',
            isError: false,
          );
        }
        fetchGroupSplits(forceRefresh: true);
        return updated ?? split;
      } else {
        Utils.showSnackbar(
          'Error',
          _extractErrorMessage(
              response.body, 'Failed to update group split: ${response.body}'),
          isError: true,
        );
      }
    } catch (e) {
      Utils.showSnackbar('Error', 'Error updating group split: $e',
          isError: true);
    } finally {
      isMutating.value = false;
    }
    return null;
  }

  /// Appends a single expense item via POST /group-splits/{splitId}/expenses
  /// and applies server-recalculated totals & member balances.
  Future<GroupSplit?> addExpenseToSplit(
    GroupSplit split,
    GroupSplitExpense expense,
  ) async {
    isMutating.value = true;
    try {
      final response = await ApiService.post(
        '/group-splits/${split.id}/expenses',
        body: expense.toMap(),
      );

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 202) {
        final isOffline = response.statusCode == 202;
        GroupSplit? updated;
        if (!isOffline) {
          updated = _parseSingleResponse(response.body, split.id);
          if (updated != null) {
            split.applyFrom(updated);
            _upsertLocalSplit(updated);
          }
        } else {
          split.expenses.add(expense);
          split.totalAmount += expense.amount;
        }
        Utils.showSnackbar(
          isOffline ? 'Offline' : 'Success',
          isOffline
              ? 'Expense saved offline. Will sync when online.'
              : 'Expense added and split recalculated!',
          isError: false,
        );
        fetchGroupSplits(forceRefresh: true);
        return updated ?? split;
      } else {
        Utils.showSnackbar(
          'Error',
          _extractErrorMessage(
              response.body, 'Failed to add expense: ${response.body}'),
          isError: true,
        );
      }
    } catch (e) {
      Utils.showSnackbar('Error', 'Error adding expense: $e', isError: true);
    } finally {
      isMutating.value = false;
    }
    return null;
  }

  /// Updates an existing expense item via PATCH /group-splits/{splitId}/expenses/{expenseId}
  /// and applies server-recalculated totals & member balances.
  Future<GroupSplit?> updateExpenseInSplit(
    GroupSplit split,
    String expenseId,
    GroupSplitExpense updatedExpense,
  ) async {
    isMutating.value = true;
    try {
      final payload = <String, dynamic>{
        'name': updatedExpense.name,
        'amount': updatedExpense.amount,
        'paid_by': updatedExpense.paidBy ?? '',
        'paid_by_phone': updatedExpense.paidByPhone ?? '',
        if (updatedExpense.date != null)
          'date': updatedExpense.date!.toIso8601String(),
        'split_type': updatedExpense.splitType ?? split.splitType,
        'split_among': updatedExpense.splitAmong ?? <String>[],
        'member_shares': updatedExpense.memberShares ?? <String, double>{},
        'notes': updatedExpense.notes ?? '',
      };

      final response = await ApiService.patch(
        '/group-splits/${split.id}/expenses/$expenseId',
        body: payload,
      );

      if (response.statusCode == 200 || response.statusCode == 202) {
        final isOffline = response.statusCode == 202;
        GroupSplit? updated;
        if (!isOffline) {
          updated = _parseSingleResponse(response.body, split.id);
          if (updated != null) {
            split.applyFrom(updated);
            _upsertLocalSplit(updated);
          }
        }
        Utils.showSnackbar(
          isOffline ? 'Offline' : 'Success',
          isOffline
              ? 'Expense update saved offline.'
              : 'Expense updated and split recalculated!',
          isError: false,
        );
        fetchGroupSplits(forceRefresh: true);
        return updated ?? split;
      } else {
        Utils.showSnackbar(
          'Error',
          _extractErrorMessage(
              response.body, 'Failed to update expense: ${response.body}'),
          isError: true,
        );
      }
    } catch (e) {
      Utils.showSnackbar('Error', 'Error updating expense: $e', isError: true);
    } finally {
      isMutating.value = false;
    }
    return null;
  }

  /// Deletes an expense item via DELETE /group-splits/{splitId}/expenses/{expenseId}
  /// and applies server-recalculated totals & member balances.
  Future<GroupSplit?> deleteExpenseFromSplit(
    GroupSplit split,
    String expenseId,
  ) async {
    isMutating.value = true;
    try {
      final response = await ApiService.delete(
        '/group-splits/${split.id}/expenses/$expenseId',
      );

      if (response.statusCode == 200 || response.statusCode == 202) {
        final isOffline = response.statusCode == 202;
        GroupSplit? updated;
        if (!isOffline) {
          updated = _parseSingleResponse(response.body, split.id);
          if (updated != null) {
            split.applyFrom(updated);
            _upsertLocalSplit(updated);
          }
        } else {
          split.expenses.removeWhere((e) => e.id == expenseId);
        }
        Utils.showSnackbar(
          isOffline ? 'Offline' : 'Success',
          isOffline
              ? 'Expense deletion queued offline.'
              : 'Expense removed and split recalculated!',
          isError: false,
        );
        fetchGroupSplits(forceRefresh: true);
        return updated ?? split;
      } else {
        Utils.showSnackbar(
          'Error',
          _extractErrorMessage(
              response.body, 'Failed to delete expense: ${response.body}'),
          isError: true,
        );
      }
    } catch (e) {
      Utils.showSnackbar('Error', 'Error deleting expense: $e', isError: true);
    } finally {
      isMutating.value = false;
    }
    return null;
  }

  /// Adds one or more members to an existing split via PUT /group-splits/{id}.
  Future<GroupSplit?> addMemberToSplit(
    GroupSplit split,
    Member newMember,
  ) async {
    return updateGroupSplit(
      split,
      partialBody: {
        'add_members': [newMember.toMap()],
      },
    );
  }

  Future<void> deleteGroupSplit(String id) async {
    final userId = Get.find<AuthService>().currentUserId;
    if (userId == null) return;

    isLoading.value = true;
    try {
      final response =
          await ApiService.delete('/group-splits/$id?user_id=$userId');
      if (response.statusCode == 200 || response.statusCode == 202) {
        final isOffline = response.statusCode == 202;
        groupSplits.removeWhere((s) => s.id == id);
        Utils.showSnackbar(
          isOffline ? 'Offline' : 'Success',
          isOffline
              ? 'Deletion queued offline.'
              : 'Group split deleted successfully!',
          isError: false,
        );
        fetchGroupSplits(forceRefresh: true);
        Get.back(); // Back from detail screen
      } else {
        Utils.showSnackbar(
          'Error',
          _extractErrorMessage(
              response.body, 'Failed to delete group split: ${response.body}'),
          isError: true,
        );
      }
    } catch (e) {
      Utils.showSnackbar('Error', 'Error deleting group split: $e',
          isError: true);
    } finally {
      isLoading.value = false;
    }
  }
}
