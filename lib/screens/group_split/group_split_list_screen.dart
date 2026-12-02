import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/controllers/group_split_controller.dart';
import 'package:spendly/models/group_split_model.dart';
import 'package:spendly/res/components/shimmer_loading.dart';
import 'package:spendly/res/routes/routes_name.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/utils/colors.dart';
import 'package:spendly/widgets/app_guide_overlay.dart';

enum _SplitFilter { all, pending, completed }

class GroupSplitListScreen extends StatefulWidget {
  const GroupSplitListScreen({super.key});

  @override
  State<GroupSplitListScreen> createState() => _GroupSplitListScreenState();
}

class _GroupSplitListScreenState extends State<GroupSplitListScreen> {
  final GroupSplitController controller = Get.find<GroupSplitController>();
  final GlobalKey _bodyKey = GlobalKey();
  final GlobalKey _newSplitFabKey = GlobalKey();
  final GlobalKey _refreshBtnKey = GlobalKey();

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  _SplitFilter _filter = _SplitFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppGuideTour.showIfFirstTime(
        context: context,
        tourId: 'group_split_list',
        steps: _buildGuideSteps(),
      );
    });
  }

  @override
  void dispose() {
    AppGuideTour.dismiss();
    _searchController.dispose();
    super.dispose();
  }

  void _showGuide() {
    AppGuideTour.start(
      context: context,
      tourId: 'group_split_list',
      steps: _buildGuideSteps(),
    );
  }

  List<GuideStep> _buildGuideSteps() {
    return [
      GuideStep(
        targetKey: _newSplitFabKey,
        title: 'Create New Group Split',
        description:
            'Tap New Split to start a shared bill or trip, add members, and choose equal or custom amounts.',
        icon: Icons.group_add_rounded,
        accentColor: AppColors.primary,
        borderRadius: 28,
      ),
      GuideStep(
        targetKey: _bodyKey,
        title: 'Your Split Groups',
        description:
            'Each card shows total bill, collected amount, and progress. Tap any split to add expenses, track who owes whom, or record payments.',
        icon: CupertinoIcons.person_3_fill,
        accentColor: Colors.deepPurple,
        borderRadius: 18,
      ),
      GuideStep(
        targetKey: _refreshBtnKey,
        title: 'Sync Latest Splits',
        description:
            'Tap Refresh anytime to sync the latest group split updates from the server.',
        icon: Icons.refresh_rounded,
        accentColor: AppColors.primary,
        borderRadius: 20,
      ),
    ];
  }

  bool _isSplitCompleted(GroupSplit split) {
    return split.totalAmount > 0 &&
        split.collectedAmount >= split.totalAmount - 0.05;
  }

  List<GroupSplit> _filteredSplits(List<GroupSplit> all) {
    return all.where((split) {
      final completed = _isSplitCompleted(split);
      if (_filter == _SplitFilter.pending && completed) return false;
      if (_filter == _SplitFilter.completed && !completed) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesTitle = split.title.toLowerCase().contains(q);
        final matchesMember =
            split.members.any((m) => m.name.toLowerCase().contains(q));
        if (!matchesTitle && !matchesMember) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.cardColor,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          onPressed: () {
            if (Navigator.canPop(context)) {
              Get.back();
            } else {
              Get.offAllNamed(RoutesName.homeView);
            }
          },
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Group Splits',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            Text(
              'Split bills & track settlements',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white54 : Colors.grey.shade500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _showGuide,
            tooltip: 'Screen Guide',
            icon: const Icon(Icons.help_outline_rounded,
                color: AppColors.primary, size: 22),
          ),
          IconButton(
            key: _refreshBtnKey,
            onPressed: () => controller.fetchGroupSplits(forceRefresh: true),
            icon: Icon(
              Icons.refresh_rounded,
              color: isDark ? Colors.white70 : Colors.black87,
              size: 21,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Container(
          key: _bodyKey,
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => controller.fetchGroupSplits(forceRefresh: true),
            child: Obx(() {
              if (controller.isLoading.value && controller.groupSplits.isEmpty) {
                return _buildLoadingShimmer();
              }

              final allSplits = controller.groupSplits;
              if (allSplits.isEmpty) {
                return _buildEmptyState(context);
              }

              final filtered = _filteredSplits(allSplits);

              return Column(
                children: [
                  _buildSummaryHeader(allSplits, isDark),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: CupertinoSearchTextField(
                      controller: _searchController,
                      placeholder: 'Search splits or members...',
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                        fontSize: 14,
                      ),
                      onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    ),
                  ),
                  _buildFilterRow(allSplits, isDark),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      child: filtered.isEmpty
                          ? _buildNoMatchesState(context)
                          : AnimationLimiter(
                              key: ValueKey('${_filter.name}_$_searchQuery'),
                              child: ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding:
                                    const EdgeInsets.fromLTRB(16, 6, 16, 96),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  final split = filtered[index];
                                  return AnimationConfiguration.staggeredList(
                                    position: index,
                                    duration: const Duration(milliseconds: 340),
                                    child: SlideAnimation(
                                      verticalOffset: 24.0,
                                      child: FadeInAnimation(
                                        child: _buildSplitCard(
                                            context, split, isDark),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: _newSplitFabKey,
        onPressed: () => Get.toNamed(RoutesName.addGroupSplit),
        backgroundColor: AppColors.primary,
        elevation: 6,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'New Split',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      itemBuilder: (_, index) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: ShimmerLoading(
          width: double.infinity,
          height: index == 0 ? 116 : 150,
          borderRadius: 20,
        ),
      ),
    );
  }

  Widget _buildSummaryHeader(List<GroupSplit> splits, bool isDark) {
    final totalBill = splits.fold<double>(0.0, (s, e) => s + e.totalAmount);
    final totalCollected =
        splits.fold<double>(0.0, (s, e) => s + e.collectedAmount);
    final pendingCount = splits.where((s) => !_isSplitCompleted(s)).length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A10E1), Color(0xFF1E60E6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E60E6).withOpacity(isDark ? 0.25 : 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${splits.length} ${splits.length == 1 ? 'Group' : 'Groups'} • $pendingCount Pending',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: totalBill),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  builder: (_, val, __) => Text(
                    '₹${NumberFormat('#,##,##0').format(val)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Total Split Volume',
                  style: TextStyle(color: Colors.white70, fontSize: 11.5),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.18)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'Settled',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
                const SizedBox(height: 3),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: totalCollected),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  builder: (_, val, __) => Text(
                    '₹${NumberFormat('#,##,##0').format(val)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow(List<GroupSplit> allSplits, bool isDark) {
    final pendingCount = allSplits.where((s) => !_isSplitCompleted(s)).length;
    final completedCount = allSplits.length - pendingCount;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          _filterChip(
              _SplitFilter.all, 'All (${allSplits.length})', isDark),
          const SizedBox(width: 8),
          _filterChip(
              _SplitFilter.pending, 'Pending ($pendingCount)', isDark),
          const SizedBox(width: 8),
          _filterChip(
              _SplitFilter.completed, 'Completed ($completedCount)', isDark),
        ],
      ),
    );
  }

  Widget _filterChip(_SplitFilter value, String label, bool isDark) {
    final selected = _filter == value;
    return PressableScale(
      onTap: () {
        if (_filter != value) {
          setState(() => _filter = value);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                )
              : null,
          color: selected
              ? null
              : (isDark ? Colors.white.withOpacity(0.06) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? Colors.transparent
                : (isDark
                    ? Colors.white.withOpacity(0.08)
                    : Colors.grey.shade200),
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.24),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.bold : FontWeight.w600,
            color: selected
                ? Colors.white
                : (isDark ? Colors.white70 : Colors.grey.shade700),
          ),
        ),
      ),
    );
  }

  Widget _buildNoMatchesState(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      children: [
        const SizedBox(height: 70),
        Icon(Icons.search_off_rounded, size: 56, color: theme.disabledColor),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'No matching splits found',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            'Try clearing your search or switching the filter.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.disabledColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: Container(
            height: constraints.maxHeight,
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.85, end: 1.0),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutBack,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withOpacity(0.16),
                          AppColors.secondary.withOpacity(0.08),
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      CupertinoIcons.person_3_fill,
                      size: 76,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'No Group Splits Yet',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Create a split group to easily track, calculate, and split bills for trips, dinners, movie outings, or rent with roommates.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.disabledColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                PressableScale(
                  onTap: () => Get.toNamed(RoutesName.addGroupSplit),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 26, vertical: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.secondary],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.28),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'Create First Split',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSplitCard(BuildContext context, GroupSplit split, bool isDark) {
    final theme = Theme.of(context);

    final double collected = split.collectedAmount;
    final double progress = split.totalAmount > 0
        ? (collected / split.totalAmount).clamp(0.0, 1.0)
        : 0.0;
    final bool isCompleted = _isSplitCompleted(split);
    final String formattedDate = DateFormat('dd MMM yyyy').format(split.date);

    return PressableScale(
      onTap: () => Get.toNamed(RoutesName.groupSplitDetail, arguments: split),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isCompleted
                ? Colors.green.withOpacity(0.28)
                : (isDark
                    ? Colors.white.withOpacity(0.07)
                    : Colors.grey.shade100),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.18 : 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Hero(
                  tag: 'split_icon_${split.id}',
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withOpacity(isDark ? 0.25 : 0.14),
                          AppColors.secondary.withOpacity(isDark ? 0.18 : 0.08),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        split.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        split.expenses.isNotEmpty
                            ? '$formattedDate • ${split.members.length} members • ${split.expenses.length} items'
                            : '$formattedDate • ${split.members.length} members',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark ? Colors.white54 : Colors.grey.shade600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? Colors.green.withOpacity(0.12)
                        : Colors.orange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isCompleted ? Colors.green : Colors.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isCompleted ? 'Completed' : 'Pending',
                        style: TextStyle(
                          color: isCompleted ? Colors.green : Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMemberAvatarStack(split.members, isDark),
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Collected / Total',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 10.5,
                            color: isDark ? Colors.white54 : Colors.grey.shade500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: '₹${collected.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: isCompleted
                                      ? Colors.green
                                      : Colors.blue.shade600,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                ),
                              ),
                              TextSpan(
                                text: ' / ₹${split.totalAmount.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: isDark
                                      ? Colors.white70
                                      : Colors.grey.shade700,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              builder: (context, animVal, _) {
                return Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: animVal,
                        backgroundColor:
                            isDark ? Colors.white10 : Colors.grey.shade100,
                        color: isCompleted ? Colors.green : AppColors.primary,
                        minHeight: 7,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${(animVal * 100).toStringAsFixed(0)}% Collected',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              split.splitType.capitalizeFirst ?? split.splitType,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.disabledColor,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 11,
                              color: theme.disabledColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberAvatarStack(List<Member> members, bool isDark) {
    final visible = members.take(4).toList();
    final extra = members.length - visible.length;
    const palette = [
      Color(0xFF5F33E1),
      Color(0xFF0284C7),
      Color(0xFF16A34A),
      Color(0xFFF97316),
    ];

    final double width = visible.isEmpty
        ? 0
        : 28.0 + (visible.length - 1) * 18.0 + (extra > 0 ? 18.0 : 0.0);

    return SizedBox(
      height: 28,
      width: width.clamp(28.0, 140.0),
      child: Stack(
        children: [
          for (int i = 0; i < visible.length; i++)
            Positioned(
              left: i * 18.0,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: palette[i % palette.length],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  visible[i].name.isNotEmpty
                      ? visible[i].name[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          if (extra > 0)
            Positioned(
              left: visible.length * 18.0,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '+$extra',
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
