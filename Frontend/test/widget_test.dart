import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pgdapgil/main.dart';

void main() {
  testWidgets('uses the PGDA Phil icon as the app logo', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == 'assets/icon/icon.png',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == 'assets/icon/icon.png',
      ),
      findsOneWidget,
    );
  });

  testWidgets('student can send only one response', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Aye'), findsOneWidget);
    expect(find.text('2,450.00 MMK'), findsOneWidget);
    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('student-response-field')),
      'I have checked the statement.',
    );
    await tester.tap(find.byKey(const Key('send-student-response')));
    await tester.pumpAndSettle();

    expect(find.text('I have checked the statement.'), findsOneWidget);
    expect(find.text('You have already sent your response.'), findsOneWidget);
    expect(find.byKey(const Key('send-student-response')), findsNothing);
  });

  testWidgets('admin can send a request to selected students', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Admin'), findsNothing);
    await tester.enterText(
      find.byKey(const Key('login-username-field')),
      'admin',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Good morning, Admin'), findsOneWidget);
    await tester.tap(find.text('Requests'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('broadcast-message-field')),
      'Please review the monthly statement.',
    );
    await tester.ensureVisible(find.text('Send to 3 students'));
    await tester.tap(find.text('Send to 3 students'));
    await tester.pumpAndSettle();

    expect(find.text('Message sent to 3 students.'), findsOneWidget);
  });

  testWidgets('admin can filter statements by month and year', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.enterText(
      find.byKey(const Key('login-username-field')),
      'admin',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();

    expect(find.text('12 records'), findsOneWidget);
    await tester.tap(find.byKey(const Key('report-month-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('January').last);
    await tester.pumpAndSettle();
    expect(find.text('January 2026'), findsOneWidget);
    expect(find.text('1 records'), findsOneWidget);

    await tester.tap(find.byKey(const Key('report-year-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2025').last);
    await tester.pumpAndSettle();
    expect(find.text('January 2025'), findsOneWidget);
    expect(find.text('1 records'), findsOneWidget);
  });

  testWidgets('admin can add income and expense entries', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.enterText(
      find.byKey(const Key('login-username-field')),
      'admin',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entries'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Expense'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('entry-amount-field')),
      '125000',
    );
    await tester.enterText(
      find.byKey(const Key('entry-description-field')),
      'Canteen supplies',
    );
    await tester.enterText(
      find.byKey(const Key('expense-voucher-field')),
      'expense-slip.jpg',
    );
    await tester.ensureVisible(find.byKey(const Key('add-expense-button')));
    await tester.tap(find.byKey(const Key('add-expense-button')));
    await tester.pumpAndSettle();
    expect(find.text('Expense added.'), findsOneWidget);
    expect(find.textContaining('Voucher attached'), findsNWidgets(2));
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();

    final incomeSegment = find.descendant(
      of: find.byKey(const Key('entry-type-selector')),
      matching: find.text('Income'),
    );
    await tester.ensureVisible(incomeSegment);
    await tester.tap(incomeSegment);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('income-student-dropdown')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('entry-amount-field')),
      '200000',
    );
    await tester.enterText(
      find.byKey(const Key('entry-description-field')),
      'Monthly payment',
    );
    await tester.ensureVisible(find.byKey(const Key('add-income-button')));
    await tester.tap(find.byKey(const Key('add-income-button')));
    await tester.pumpAndSettle();
    expect(find.text('Income added.'), findsOneWidget);

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('2,030,000.00 MMK'), findsOneWidget);
    expect(find.text('1,341,000.00 MMK'), findsOneWidget);
  });

  testWidgets('student can view monthly contributions without edit controls', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();

    expect(find.text('Monthly contributions'), findsOneWidget);
    expect(find.text('550,000.00 MMK'), findsOneWidget);
    expect(find.text('Aye Chan'), findsOneWidget);
    expect(find.text('Thiri Win'), findsOneWidget);
    expect(find.textContaining('Add income'), findsNothing);
    expect(find.textContaining('Edit'), findsNothing);

    final ayeChanRow = find.byKey(const Key('contribution-student-1'));
    await tester.ensureVisible(ayeChanRow);
    await tester.tap(ayeChanRow);
    await tester.pumpAndSettle();
    expect(find.text('Contribution list'), findsOneWidget);
    expect(find.text('Class activity contribution'), findsOneWidget);
    expect(find.text('Monthly contribution'), findsOneWidget);
    expect(find.text('300,000.00 MMK'), findsNWidgets(2));
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('login infers role and rejects invalid credentials', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.enterText(
      find.byKey(const Key('login-username-field')),
      'unknown-user',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect username or password.'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login-username-field')),
      'admin',
    );
    await tester.enterText(
      find.byKey(const Key('login-password-field')),
      '123456',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Admin'), findsOneWidget);
  });
}
