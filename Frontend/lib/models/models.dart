part of '../app.dart';

enum PortalRole { student, admin }

class MockStudent {
  MockStudent({
    required this.id,
    required this.name,
    required this.rollNo,
    required this.balance,
    required this.paid,
  });

  final int id;
  final String name;
  final String rollNo;
  final double balance;
  final double paid;
  bool hasResponded = false;
  String? response;
  // All-time / selected-month contribution count, filled in by the
  // reports endpoints (0 when the server did not provide one).
  int contributionCount = 0;
}

/// A student group created by the admin. Members carry their all-time
/// total in `paid` (see GroupController::loadGroup).
class MockGroup {
  MockGroup({
    required this.id,
    required this.name,
    this.description,
    required this.members,
    required this.totalContributed,
  });

  final int id;
  final String name;
  final String? description;
  final List<MockStudent> members;
  final double totalContributed;
}

class MockMessage {
  MockMessage({
    this.id = 0,
    required this.text,
    required this.date,
    required this.studentIds,
  });

  final int id;
  final String text;
  final DateTime date;
  final Set<int> studentIds;
}

class MockMonthlyStatement {
  const MockMonthlyStatement({
    required this.date,
    required this.incomeAmount,
    required this.expenseAmount,
    required this.balance,
    required this.totalRemaining,
  });

  final DateTime date;
  final double incomeAmount;
  final double expenseAmount;
  final double balance;
  final double totalRemaining;
}

class MockIncome {
  const MockIncome({
    required this.studentId,
    required this.date,
    required this.amount,
    required this.description,
  });

  final int studentId;
  final DateTime date;
  final double amount;
  final String description;
}

class MockExpense {
  const MockExpense({
    required this.date,
    required this.amount,
    required this.description,
    this.voucherImage,
  });

  final DateTime date;
  final double amount;
  final String description;
  final String? voucherImage;
}
