part of '../app.dart';

class MockData {
  static List<MockStudent> createStudents() => [
    MockStudent(
      id: 1,
      name: 'Aye Chan',
      rollNo: 'STU-001',
      balance: 2450,
      paid: 1800,
    ),
    MockStudent(
      id: 2,
      name: 'Thiri Win',
      rollNo: 'STU-002',
      balance: 1950,
      paid: 2300,
    ),
    MockStudent(
      id: 3,
      name: 'Mg Mg',
      rollNo: 'STU-003',
      balance: 1200,
      paid: 1500,
    ),
    MockStudent(
      id: 4,
      name: 'Su Su',
      rollNo: 'STU-004',
      balance: 850,
      paid: 2100,
    ),
    MockStudent(
      id: 5,
      name: 'Htet Aung',
      rollNo: 'STU-005',
      balance: 3000,
      paid: 900,
    ),
  ];

  static List<MockMessage> createMessages() => [
    MockMessage(
      text: 'Please check your monthly contribution statement.',
      date: DateTime(2026, 12, 4),
      studentIds: {1, 2, 3, 4, 5},
    ),
  ];

  static List<MockIncome> createIncomes() => [
    MockIncome(
      studentId: 1,
      date: DateTime(2026, 12, 2),
      amount: 250000,
      description: 'Monthly contribution',
    ),
    MockIncome(
      studentId: 1,
      date: DateTime(2026, 12, 5),
      amount: 50000,
      description: 'Class activity contribution',
    ),
    MockIncome(
      studentId: 2,
      date: DateTime(2026, 12, 3),
      amount: 250000,
      description: 'Monthly contribution',
    ),
    MockIncome(
      studentId: 3,
      date: DateTime(2026, 11, 28),
      amount: 150000,
      description: 'Class event contribution',
    ),
  ];

  static List<MockExpense> createExpenses() => [
    MockExpense(
      date: DateTime(2026, 12, 1),
      amount: 85000,
      description: 'Class event supplies',
      voucherImage: 'supplies_receipt.jpg',
    ),
    MockExpense(
      date: DateTime(2026, 11, 20),
      amount: 45000,
      description: 'Printing and copies',
    ),
  ];

  static List<MockMonthlyStatement> createMonthlyStatements() => [
    for (var year = 2024; year <= 2030; year++)
      for (var month = 1; month <= 12; month++) _monthlyStatement(year, month),
  ];

  static MockMonthlyStatement _monthlyStatement(int year, int month) {
    final yearOffset = year - 2024;
    final incomeAmount = 1250000.0 + month * 25000.0 + yearOffset * 140000.0;
    final expenseAmount = 850000.0 + month * 18000.0 + yearOffset * 75000.0;
    final balance = incomeAmount - expenseAmount;

    return MockMonthlyStatement(
      date: DateTime(year, month),
      incomeAmount: incomeAmount,
      expenseAmount: expenseAmount,
      balance: balance,
      totalRemaining: 4500000.0 + yearOffset * 1200000.0 + month * balance,
    );
  }
}
