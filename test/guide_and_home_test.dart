import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spendly/models/group_split_model.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/models/notification_model.dart';
import 'package:spendly/screens/group_split/widgets/detail_header_card.dart';
import 'package:spendly/screens/group_split/widgets/detail_stats_card.dart';
import 'package:spendly/screens/group_split/widgets/member_contribution_tile.dart';
import 'package:spendly/screens/home/widgets/quick_actions_row.dart';
import 'package:spendly/utils/app_translations.dart';
import 'package:spendly/utils/category_usage_helper.dart';
import 'package:spendly/widgets/animated_calendar_picker.dart';
import 'package:spendly/widgets/app_guide_overlay.dart';
import 'package:spendly/widgets/dynamic_category_selector.dart';
import 'package:spendly/widgets/entry_date_selector.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('QuickActionsRow renders curated shortcuts without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final user = MyUser(
      userId: 'u1',
      email: 'test@example.com',
      name: 'Test User',
      phoneNumber: '9999999999',
      lastLogin: Timestamp.now(),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: QuickActionsRow(myUser: user),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add Income'), findsOneWidget);
    expect(find.text('Add Expense'), findsOneWidget);
    expect(find.text('Add Loan'), findsOneWidget);
    expect(find.text('Group Splits'), findsOneWidget);
    expect(find.text('All Income'), findsOneWidget);
    expect(find.text('All Expense'), findsOneWidget);
    expect(find.text('Business Center'), findsOneWidget);
    expect(find.text('Create Invoice'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppGuideTour displays tooltips and steps through Back/Next/Got it',
      (WidgetTester tester) async {
    final key1 = GlobalKey();
    final key2 = GlobalKey();
    late BuildContext capturedContext;

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              capturedContext = context;
              return Column(
                children: [
                  const SizedBox(height: 60),
                  SizedBox(key: key1, width: 120, height: 48),
                  const SizedBox(height: 40),
                  SizedBox(key: key2, width: 120, height: 48),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();

    await AppGuideTour.start(
      context: capturedContext,
      tourId: 'widget_test_tour',
      steps: [
        GuideStep(
          targetKey: key1,
          title: 'First Control',
          description: 'Explains what the first control does.',
        ),
        GuideStep(
          targetKey: key2,
          title: 'Second Control',
          description: 'Explains what the second control does.',
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('First Control'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Second Control'), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(find.text('First Control'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    expect(find.text('Second Control'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Group split animated cards and member tile render smoothly',
      (WidgetTester tester) async {
    final member = Member(
      name: 'Alice',
      phone: '9876543210',
      shareAmount: 500,
      paidAmount: 0.0.obs,
      isPaid: false.obs,
    );
    var toggled = false;

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                const DetailHeaderCard(
                  title: 'Goa Trip',
                  formattedDate: '02 Dec 2026',
                  splitType: 'equal',
                  heroTag: 'split_icon_test',
                ),
                const DetailStatsCard(
                  totalAmount: 1000,
                  collected: 500,
                  remaining: 500,
                  progress: 0.5,
                  isCompleted: false,
                  paidCount: 1,
                  totalMembers: 2,
                ),
                MemberContributionTile(
                  member: member,
                  onTogglePaid: () {
                    toggled = true;
                    member.isPaid.value = !member.isPaid.value;
                  },
                  onNotify: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Goa Trip'), findsOneWidget);
    expect(find.text('50% Settled'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    expect(toggled, isTrue);
    expect(find.text('Paid'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('EntryDateSelector and AnimatedCalendarPicker support past dates',
      (WidgetTester tester) async {
    DateTime current = DateTime(2026, 12, 2);

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Padding(
              padding: const EdgeInsets.all(16),
              child: EntryDateSelector(
                label: 'Expense Date',
                selectedDate: current,
                firstDate: DateTime(2015),
                lastDate: DateTime(2035),
                onDateChanged: (d) => setState(() => current = d),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Yesterday'));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 1));
    expect(current.year, yesterday.year);
    expect(current.month, yesterday.month);
    expect(current.day, yesterday.day);

    // Open animated calendar picker and pick a previous day in the month
    await tester.tap(find.byIcon(Icons.calendar_month_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Confirm Date'), findsOneWidget);

    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Date'));
    await tester.pumpAndSettle();

    expect(current.day, 1);
  });

  testWidgets('AnimatedCalendarPicker.showDateRange selects range cleanly',
      (WidgetTester tester) async {
    DateTimeRange? pickedRange;

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                pickedRange = await AnimatedCalendarPicker.showDateRange(
                  context: context,
                  firstDate: DateTime(2015),
                  lastDate: DateTime(2030),
                );
              },
              child: const Text('Open Range'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Range'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Last 7 Days'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Date'));
    await tester.pumpAndSettle();

    expect(pickedRange, isNotNull);
    expect(tester.takeException(), isNull);
  });

  test('CategoryUsageHelper sorts most-used categories to top dynamically', () {
    final categories = [
      {'name': 'Food', 'icon': Icons.fastfood, 'color': Colors.orange},
      {'name': 'Transport', 'icon': Icons.directions_car, 'color': Colors.blue},
      {'name': 'Shopping', 'icon': Icons.local_mall, 'color': Colors.green},
    ];
    final transactions = [
      {'category': 'Shopping'},
      {'category': 'Shopping'},
      {'category': 'Shopping'},
      {'category': 'Transport'},
    ];

    final counts = CategoryUsageHelper.getUsageCounts(
      baseStorageKey: 'test_usage_key',
      userId: 'test_user_sort',
      transactions: transactions,
    );
    final sorted = CategoryUsageHelper.sortByUsage(
      categories: categories,
      counts: counts,
    );

    expect(sorted[0]['name'], 'Shopping');
    expect(sorted[1]['name'], 'Transport');
    expect(sorted[2]['name'], 'Food');
  });

  testWidgets('DynamicCategorySelector shows top used category first with badge',
      (WidgetTester tester) async {
    String selected = '';
    final sorted = [
      {'name': 'Shopping', 'icon': Icons.local_mall, 'color': Colors.green},
      {'name': 'Food', 'icon': Icons.fastfood, 'color': Colors.orange},
      {'name': 'Travel', 'icon': Icons.flight, 'color': Colors.teal},
    ];

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Padding(
              padding: const EdgeInsets.all(16),
              child: DynamicCategorySelector(
                sortedCategories: sorted,
                usageCounts: const {'Shopping': 8, 'Food': 2},
                selectedCategory: selected,
                onSelected: (v) => setState(() => selected = v),
                accentColor: Colors.redAccent,
                pickerTitle: 'Select Category',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Top'), findsOneWidget);
    await tester.tap(find.text('Shopping'));
    await tester.pumpAndSettle();
    expect(selected, 'Shopping');
  });

  test('NotificationModel distinguishes push and local notifications', () {
    final localNotif = NotificationModel.fromJson({
      'id': 'l1',
      'title': 'Daily Reminder',
      'body': 'Log today',
      'timestamp': DateTime(2026, 12, 2).toIso8601String(),
      'data': {'type': 'daily_reminder'},
    });
    final pushNotif = NotificationModel(
      id: 'p1',
      title: 'Invoice Paid',
      body: 'Payment received',
      timestamp: DateTime(2026, 12, 2),
      data: const {'target_screen': 'invoice_list'},
      source: 'push',
    );

    expect(localNotif.isLocal, isTrue);
    expect(localNotif.source, 'local');
    expect(pushNotif.isLocal, isFalse);
    expect(pushNotif.toJson()['source'], 'push');
  });
}
