import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/res/components/custom_button.dart';

void main() {
  testWidgets(
      'CustomButton shows loader during async onPressed and blocks duplicate taps',
      (WidgetTester tester) async {
    int tapCount = 0;
    final completer = Completer<void>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomButton(
            text: 'Save Record',
            onPressed: () async {
              tapCount++;
              await completer.future;
            },
          ),
        ),
      ),
    );

    expect(find.text('Save Record'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.byType(CustomButton));
    await tester.pump();

    expect(tapCount, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Second tap while still loading should be ignored (AbsorbPointer blocks it).
    await tester.tap(find.byType(CustomButton), warnIfMissed: false);
    await tester.pump();
    expect(tapCount, 1);

    completer.complete();
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Save Record'), findsOneWidget);

    // Can tap again after completion.
    await tester.tap(find.byType(CustomButton));
    await tester.pumpAndSettle();
    expect(tapCount, 2);
  });

  testWidgets('CustomButton ignores taps when isDisabled or isLoading is true',
      (WidgetTester tester) async {
    int tapCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              CustomButton(
                text: 'Disabled',
                isDisabled: true,
                onPressed: () {
                  tapCount++;
                },
              ),
              CustomButton(
                text: 'External Loading',
                isLoading: true,
                isOutlined: true,
                onPressed: () {
                  tapCount++;
                },
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Disabled'), warnIfMissed: false);
    await tester.tap(find.byType(CircularProgressIndicator), warnIfMissed: false);
    await tester.pump();

    expect(tapCount, 0);
  });
}
