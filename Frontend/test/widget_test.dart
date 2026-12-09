import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pgdapgil/main.dart';
import 'package:pgdapgil/services/api_service.dart';

/// A stateful fake API that answers like the real backend, so widget
/// tests never touch the network. It mirrors the seed data used by the
/// backend tests: Aye Chan (STU-001) contributed 300,000 in Dec 2026,
/// Thiri Win 250,000, Mg Mg 150,000 in Nov 2026.
class FakeApiService extends ApiService {
  String _role = 'student';
  bool _responded = false;
  String? _responseText;

  final List<Map<String, dynamic>> _students = [
    {
      'id': 1,
      'name': 'Aye Chan',
      'roll_no': 'STU-001',
      'balance': 1000.0,
      'paid': 2450.0,
      'has_responded': false,
      'response': null,
    },
    {
      'id': 2,
      'name': 'Thiri Win',
      'roll_no': 'STU-002',
      'balance': 0.0,
      'paid': 0.0,
      'has_responded': false,
      'response': null,
    },
    {
      'id': 3,
      'name': 'Mg Mg',
      'roll_no': 'STU-003',
      'balance': 0.0,
      'paid': 0.0,
      'has_responded': false,
      'response': null,
    },
    {
      'id': 4,
      'name': 'Su Su',
      'roll_no': 'STU-004',
      'balance': 0.0,
      'paid': 0.0,
      'has_responded': false,
      'response': null,
    },
    {
      'id': 5,
      'name': 'Htet Aung',
      'roll_no': 'STU-005',
      'balance': 0.0,
      'paid': 0.0,
      'has_responded': false,
      'response': null,
    },
  ];

  final List<Map<String, dynamic>> _incomes = [
    {
      'id': 1,
      'student_id': 1,
      'student_name': 'Aye Chan',
      'student_roll_no': 'STU-001',
      'date': '2026-12-02',
      'amount': 250000.0,
      'description': 'Monthly contribution',
    },
    {
      'id': 2,
      'student_id': 1,
      'student_name': 'Aye Chan',
      'student_roll_no': 'STU-001',
      'date': '2026-12-05',
      'amount': 50000.0,
      'description': 'Class activity contribution',
    },
    {
      'id': 3,
      'student_id': 2,
      'student_name': 'Thiri Win',
      'student_roll_no': 'STU-002',
      'date': '2026-12-03',
      'amount': 250000.0,
      'description': 'Monthly contribution',
    },
    {
      'id': 4,
      'student_id': 3,
      'student_name': 'Mg Mg',
      'student_roll_no': 'STU-003',
      'date': '2026-11-28',
      'amount': 150000.0,
      'description': 'Class event contribution',
    },
  ];

  final List<Map<String, dynamic>> _expenses = [];

  final List<Map<String, dynamic>> _messages = [
    {
      'id': 1,
      'text': 'Please check the monthly statement.',
      'created_at': '2026-12-04 08:00:00',
      'student_ids': [1, 2, 3, 4, 5],
    },
  ];

  late final List<Map<String, dynamic>> _statements = _buildStatements();

  static List<Map<String, dynamic>> _buildStatements() {
    // 2026: income 150,000/month (Dec 180,000), expense 100,000/month
    // (Dec 116,000) -> totals 1,830,000 / 1,216,000. Adding the test's
    // income (200,000) and expense (125,000) in December makes the
    // totals 2,030,000 / 1,341,000, like the real backend's statement
    // refresh. Plus one January 2025 statement for the year filter test.
    final statements = <Map<String, dynamic>>[];
    var remaining = 0.0;
    for (var month = 1; month <= 12; month++) {
      final income = month == 12 ? 180000.0 : 150000.0;
      final expense = month == 12 ? 116000.0 : 100000.0;
      remaining += income - expense;
      statements.add({
        'year': 2026,
        'month': month,
        'income_amount': income,
        'expense_amount': expense,
        'balance': income - expense,
        'total_remaining': remaining,
      });
    }
    statements.add({
      'year': 2025,
      'month': 1,
      'income_amount': 120000.0,
      'expense_amount': 80000.0,
      'balance': 40000.0,
      'total_remaining': 40000.0,
    });
    return statements;
  }

  Map<String, dynamic> _studentMe() {
    final me = Map<String, dynamic>.from(_students.first);
    me['has_responded'] = _responded;
    me['response'] = _responseText;
    return {'student': me};
  }

  Map<String, dynamic> _contributions(int month, int year) {
    if (month == 12 && year == 2026) {
      return {
        'month': month,
        'year': year,
        'total_income': 550000.0,
        'students': [
          {
            'id': 1,
            'name': 'Aye Chan',
            'roll_no': 'STU-001',
            'contribution_count': 2,
            'total': 300000.0,
            'incomes': [
              {
                'id': 2,
                'student_id': 1,
                'date': '2026-12-05',
                'amount': 50000.0,
                'description': 'Class activity contribution',
              },
              {
                'id': 1,
                'student_id': 1,
                'date': '2026-12-02',
                'amount': 250000.0,
                'description': 'Monthly contribution',
              },
            ],
          },
          {
            'id': 2,
            'name': 'Thiri Win',
            'roll_no': 'STU-002',
            'contribution_count': 1,
            'total': 250000.0,
            'incomes': [
              {
                'id': 3,
                'student_id': 2,
                'date': '2026-12-03',
                'amount': 250000.0,
                'description': 'Monthly contribution',
              },
            ],
          },
        ],
      };
    }
    return {
      'month': month,
      'year': year,
      'total_income': 0.0,
      'students': [],
    };
  }

  void _bumpStatement(int year, int month, double income, double expense) {
    for (final statement in _statements) {
      if (statement['year'] == year && statement['month'] == month) {
        statement['income_amount'] =
            (statement['income_amount'] as double) + income;
        statement['expense_amount'] =
            (statement['expense_amount'] as double) + expense;
        statement['balance'] =
            (statement['income_amount'] as double) -
            (statement['expense_amount'] as double);
        return;
      }
    }
  }

  @override
  Future<Map<String, dynamic>> get(String path) async {
    if (path == '/auth/me') {
      return {
        'user': {
          'id': _role == 'admin' ? 1 : 2,
          'username': _role == 'admin' ? 'admin' : 'STU-001',
          'role': _role,
          'roll_no': _role == 'admin' ? null : 'STU-001',
          'student_id': _role == 'admin' ? null : 1,
          'name': _role == 'admin' ? null : 'Aye Chan',
          'balance': _role == 'admin' ? null : 1000.0,
          'paid': _role == 'admin' ? null : 2450.0,
        },
      };
    }
    if (path == '/students/me') return _studentMe();
    if (path == '/messages') return {'messages': _messages};
    if (path == '/incomes/mine') {
      return {
        'incomes': _incomes.where((i) => i['student_id'] == 1).toList(),
      };
    }
    if (path == '/reports/all-students') {
      return {
        'students': [
          {
            'id': 1,
            'name': 'Aye Chan',
            'roll_no': 'STU-001',
            'contribution_count': 2,
            'total': 300000.0,
          },
          {
            'id': 2,
            'name': 'Thiri Win',
            'roll_no': 'STU-002',
            'contribution_count': 1,
            'total': 250000.0,
          },
          {
            'id': 3,
            'name': 'Mg Mg',
            'roll_no': 'STU-003',
            'contribution_count': 1,
            'total': 150000.0,
          },
          {
            'id': 4,
            'name': 'Su Su',
            'roll_no': 'STU-004',
            'contribution_count': 0,
            'total': 0.0,
          },
          {
            'id': 5,
            'name': 'Htet Aung',
            'roll_no': 'STU-005',
            'contribution_count': 0,
            'total': 0.0,
          },
        ],
      };
    }
    if (path.startsWith('/reports/student-contributions')) {
      final uri = Uri.parse('http://fake$path');
      return _contributions(
        int.parse(uri.queryParameters['month'] ?? '0'),
        int.parse(uri.queryParameters['year'] ?? '0'),
      );
    }
    if (path == '/groups') return {'groups': []};
    if (path == '/students') {
      final students = _students.map((s) {
        final copy = Map<String, dynamic>.from(s);
        if (copy['id'] == 1) {
          copy['has_responded'] = _responded;
          copy['response'] = _responseText;
        }
        return copy;
      }).toList();
      return {'students': students};
    }
    if (path == '/incomes') return {'incomes': _incomes};
    if (path == '/expenses') return {'expenses': _expenses};
    if (path == '/reports') return {'statements': _statements};
    throw Exception('Unknown fake endpoint: $path');
  }

  @override
  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    if (path == '/auth/login') {
      if (body['username'] == 'STU-001' && body['password'] == '123456') {
        _role = 'student';
        return {
          'token': 'fake-student-token',
          'user': {'id': 2, 'username': 'STU-001', 'role': 'student'},
        };
      }
      if (body['username'] == 'admin' && body['password'] == '123456') {
        _role = 'admin';
        return {
          'token': 'fake-admin-token',
          'user': {'id': 1, 'username': 'admin', 'role': 'admin'},
        };
      }
      throw Exception('Incorrect username or password.');
    }
    if (path == '/messages') return {};
    if (path == '/messages/1/response') {
      _responded = true;
      _responseText = body['response'] as String?;
      return {};
    }
    if (path == '/incomes') {
      final income = {
        'id': _incomes.length + 1,
        'student_id': body['student_id'],
        'date': body['date'],
        'amount': (body['amount'] as num).toDouble(),
        'description': body['description'],
      };
      _incomes.add(income);
      final date = DateTime.parse(body['date'] as String);
      _bumpStatement(
        date.year,
        date.month,
        (body['amount'] as num).toDouble(),
        0,
      );
      return {'income': income};
    }
    if (path == '/students') {
      final student = {
        'id': _students.length + 1,
        'name': body['name'],
        'roll_no': body['roll_no'],
        'balance': (body['balance'] as num?)?.toDouble() ?? 0.0,
        'paid': (body['paid'] as num?)?.toDouble() ?? 0.0,
        'has_responded': false,
        'response': null,
      };
      _students.add(student);
      return {'student': student};
    }
    throw Exception('Unknown fake endpoint: $path');
  }

  @override
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required Map<String, String> fields,
    String? fileFieldName,
    XFile? file,
  }) async {
    if (path == '/expenses') {
      final expense = {
        'id': _expenses.length + 1,
        'date': fields['date'],
        'amount': double.parse(fields['amount'] ?? '0'),
        'description': fields['description'],
        'voucher_image': file == null ? null : 'uploads/vouchers/${file.name}',
      };
      _expenses.add(expense);
      final date = DateTime.parse(fields['date'] ?? '2026-12-06');
      _bumpStatement(
        date.year,
        date.month,
        0,
        double.parse(fields['amount'] ?? '0'),
      );
      return {'expense': expense};
    }
    throw Exception('Unknown fake endpoint: $path');
  }

  @override
  Future<String> getText(String path) async {
    if (path.startsWith('/reports/export')) {
      return 'Date,Type,Student,Description,Amount (MMK)\n'
          '2026-12-02,Income,Aye Chan (STU-001),Monthly contribution,250000.00\n'
          '\n'
          'Total income (MMK),250000.00\n'
          'Total expenses (MMK),0.00\n'
          'Net balance (MMK),250000.00\n';
    }
    throw Exception('Unknown fake endpoint: $path');
  }

  @override
  Future<Map<String, dynamic>> put(
    String path,
    Map<String, dynamic> body,
  ) async {
    throw Exception('Unknown fake endpoint: $path');
  }

  @override
  Future<Map<String, dynamic>> delete(String path) async {
    throw Exception('Unknown fake endpoint: $path');
  }
}

String _expectedGreeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'Good morning, Admin';
  if (hour < 17) return 'Good afternoon, Admin';
  return 'Good evening, Admin';
}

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
    await tester.pumpWidget(MyApp(apiService: FakeApiService()));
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

  testWidgets('student has no Profile tab', (tester) async {
    await tester.pumpWidget(MyApp(apiService: FakeApiService()));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Profile'), findsNothing);
  });

  testWidgets('admin can send a request to selected students', (tester) async {
    await tester.pumpWidget(MyApp(apiService: FakeApiService()));
    expect(find.text('Admin'), findsNothing);
    await tester.enterText(
      find.byKey(const Key('login-username-field')),
      'admin',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text(_expectedGreeting()), findsOneWidget);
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
    await tester.pumpWidget(MyApp(apiService: FakeApiService()));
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
    await tester.pumpWidget(MyApp(apiService: FakeApiService()));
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
    await tester.ensureVisible(find.byKey(const Key('add-expense-button')));
    await tester.tap(find.byKey(const Key('add-expense-button')));
    await tester.pumpAndSettle();
    expect(find.text('Expense added.'), findsOneWidget);
    expect(find.text('Canteen supplies'), findsOneWidget);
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
    await tester.pumpWidget(MyApp(apiService: FakeApiService()));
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
    await tester.pumpWidget(MyApp(apiService: FakeApiService()));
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
    expect(find.text(_expectedGreeting()), findsOneWidget);
  });

  testWidgets('admin can search students by name', (tester) async {
    await tester.pumpWidget(MyApp(apiService: FakeApiService()));
    await tester.enterText(
      find.byKey(const Key('login-username-field')),
      'admin',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Students'));
    await tester.pumpAndSettle();

    expect(find.text('Aye Chan'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('student-search-field')),
      'Thiri',
    );
    await tester.pumpAndSettle();
    expect(find.text('Thiri Win'), findsOneWidget);
    expect(find.text('Aye Chan'), findsNothing);
  });

  testWidgets('admin can export the selected month as CSV', (tester) async {
    await tester.pumpWidget(MyApp(apiService: FakeApiService()));
    await tester.enterText(
      find.byKey(const Key('login-username-field')),
      'admin',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();

    // No export button until a month is picked.
    expect(find.byKey(const Key('export-csv-button')), findsNothing);
    await tester.tap(find.byKey(const Key('report-month-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('December').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('export-csv-button')));
    await tester.pumpAndSettle();

    expect(find.text('Monthly CSV'), findsOneWidget);
    expect(find.textContaining('Total income (MMK),250000.00'), findsOneWidget);
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(find.text('CSV copied to clipboard.'), findsOneWidget);
  });

  testWidgets('fake api records a voucher on multipart expense upload', (
    tester,
  ) async {
    final fake = FakeApiService();
    final file = XFile.fromData(
      utf8.encode('fake-image-bytes'),
      name: 'expense-slip.jpg',
    );
    final result = await fake.postMultipart(
      '/expenses',
      fields: {
        'date': '2026-12-15',
        'amount': '60000',
        'description': 'Printing',
      },
      fileFieldName: 'voucher_image',
      file: file,
    );
    expect(result['expense']['voucher_image'], 'uploads/vouchers/expense-slip.jpg');
    final expenses = await fake.get('/expenses');
    expect((expenses['expenses'] as List).length, 1);
  });
}
