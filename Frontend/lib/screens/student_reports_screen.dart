part of '../app.dart';

class _StudentReportsPage extends StatelessWidget {
  const _StudentReportsPage({
    required this.students,
    required this.incomes,
    required this.allStudents,
    required this.groups,
    required this.selectedMonth,
    required this.selectedYear,
    required this.onMonthChanged,
    required this.onYearChanged,
  });

  /// Contributors in the selected month (students + their incomes).
  final List<MockStudent> students;
  final List<MockIncome> incomes;

  /// Every student in the class, with all-time totals in `paid` and
  /// `contributionCount`.
  final List<MockStudent> allStudents;

  /// Admin-created student groups (visible to students too).
  final List<MockGroup> groups;
  final int selectedMonth;
  final int selectedYear;
  final ValueChanged<int> onMonthChanged;
  final ValueChanged<int> onYearChanged;

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    final monthIncomes =
        incomes
            .where(
              (income) =>
                  income.date.year == selectedYear &&
                  income.date.month == selectedMonth,
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    final studentsWithIncome =
        students
            .map((student) {
              final studentIncomes = monthIncomes
                  .where((income) => income.studentId == student.id)
                  .toList();
              final total = studentIncomes.fold<double>(
                0,
                (sum, income) => sum + income.amount,
              );
              return (student: student, incomes: studentIncomes, total: total);
            })
            .where((entry) => entry.incomes.isNotEmpty)
            .toList()
          ..sort((a, b) => b.total.compareTo(a.total));
    final totalIncome = monthIncomes.fold<double>(
      0,
      (sum, income) => sum + income.amount,
    );

    return _PageScroll(
      children: [
        const _PageHeading(
          eyebrow: 'READ-ONLY FINANCIAL REPORT',
          title: 'Monthly contributions',
          subtitle: 'See who contributed and open a student to view details.',
        ),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('Select month and year'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<int>(
                      key: const Key('student-report-month-dropdown'),
                      initialValue: selectedMonth,
                      isExpanded: true,
                      decoration: _fieldDecoration(hint: 'Month'),
                      items: [
                        for (var month = 1; month <= _months.length; month++)
                          DropdownMenuItem(
                            value: month,
                            child: Text(_months[month - 1]),
                          ),
                      ],
                      onChanged: (month) {
                        if (month != null) onMonthChanged(month);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      key: const Key('student-report-year-dropdown'),
                      initialValue: selectedYear,
                      isExpanded: true,
                      decoration: _fieldDecoration(hint: 'Year'),
                      items: [
                        for (var year = 2024; year <= 2030; year++)
                          DropdownMenuItem(value: year, child: Text('$year')),
                      ],
                      onChanged: (year) {
                        if (year != null) onYearChanged(year);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _MetricCard(
          title: '${_months[selectedMonth - 1]} $selectedYear total income',
          amount: _money(totalIncome),
          icon: Icons.south_west_rounded,
          accent: _lime,
        ),
        const SizedBox(height: 22),
        _SectionTitle(
          title: 'Students who contributed',
          trailing: '${studentsWithIncome.length} students',
        ),
        const SizedBox(height: 12),
        if (studentsWithIncome.isEmpty)
          const _Panel(
            child: _EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No contributions for this month',
              subtitle: 'Choose a different month or year to view records.',
            ),
          )
        else
          for (final entry in studentsWithIncome) ...[
            _StudentContributionCard(
              student: entry.student,
              contributionCount: entry.incomes.length,
              total: entry.total,
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => _StudentContributionDetails(
                  student: entry.student,
                  incomes: entry.incomes,
                  month: selectedMonth,
                  year: selectedYear,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 22),
        _SectionTitle(
          title: 'All students',
          trailing: '${allStudents.length} students',
        ),
        const SizedBox(height: 12),
        if (allStudents.isEmpty)
          const _Panel(
            child: _EmptyState(
              icon: Icons.people_alt_outlined,
              title: 'No students yet',
              subtitle: 'Students will appear here once added.',
            ),
          )
        else
          for (final student in allStudents) ...[
            _AllStudentRow(student: student),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 22),
        _SectionTitle(
          title: 'Groups',
          trailing: '${groups.length} ${groups.length == 1 ? 'group' : 'groups'}',
        ),
        const SizedBox(height: 12),
        if (groups.isEmpty)
          const _Panel(
            child: _EmptyState(
              icon: Icons.groups_2_outlined,
              title: 'No groups yet',
              subtitle: 'Groups created by the admin will appear here.',
            ),
          )
        else
          for (final group in groups) ...[
            _GroupCard(group: group),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 8),
        const _InfoBanner(
          icon: Icons.lock_outline_rounded,
          title: 'Read-only report',
          subtitle:
              'Student accounts cannot add, edit, or remove transactions.',
        ),
      ],
    );
  }
}

/// One row of the "All students" list: name, roll number, all-time
/// total contributed and number of payments. Read-only, no tap action.
class _AllStudentRow extends StatelessWidget {
  const _AllStudentRow({required this.student});

  final MockStudent student;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          _InitialsAvatar(name: student.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${student.rollNo} · ${student.contributionCount} '
                  '${student.contributionCount == 1 ? 'payment' : 'payments'}',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            _money(student.paid),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// One group card on the student Reports page: name, description,
/// members and the group's total contributed. Read-only.
class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final MockGroup group;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_outlined, color: _ink),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  group.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                _money(group.totalContributed),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (group.description != null) ...[
            const SizedBox(height: 8),
            Text(
              group.description!,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '${group.members.length} '
            '${group.members.length == 1 ? 'member' : 'members'}: '
            '${group.members.map((m) => m.name).join(', ')}',
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _StudentContributionCard extends StatelessWidget {
  const _StudentContributionCard({
    required this.student,
    required this.contributionCount,
    required this.total,
    required this.onTap,
  });

  final MockStudent student;
  final int contributionCount;
  final double total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        key: Key('contribution-student-${student.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              _InitialsAvatar(name: student.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${student.rollNo} · $contributionCount '
                      '${contributionCount == 1 ? 'payment' : 'payments'}',
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _money(total),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'VIEW DETAILS  ›',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentContributionDetails extends StatelessWidget {
  const _StudentContributionDetails({
    required this.student,
    required this.incomes,
    required this.month,
    required this.year,
  });

  final MockStudent student;
  final List<MockIncome> incomes;
  final int month;
  final int year;

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    final total = incomes.fold<double>(0, (sum, income) => sum + income.amount);
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        decoration: const BoxDecoration(
          color: _canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${student.rollNo} · ${_months[month - 1]} $year',
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('close-contribution-details'),
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _lime,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL CONTRIBUTED',
                      style: TextStyle(
                        color: Color(0xFF47552B),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 5),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _money(total),
                        maxLines: 1,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Contribution list',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                itemCount: incomes.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final income = incomes[index];
                  return _Panel(
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: _lime.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.south_west_rounded,
                            color: _ink,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                income.description,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${income.date.day.toString().padLeft(2, '0')} '
                                '${_months[income.date.month - 1]} '
                                '${income.date.year}',
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _money(income.amount),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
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
    );
  }
}
