part of '../app.dart';

class _AdminEntryPage extends StatefulWidget {
  const _AdminEntryPage({
    required this.students,
    required this.incomes,
    required this.expenses,
    required this.onAddIncome,
    required this.onAddExpense,
  });

  final List<MockStudent> students;
  final List<MockIncome> incomes;
  final List<MockExpense> expenses;
  final ValueChanged<MockIncome> onAddIncome;
  final void Function(MockExpense expense, {XFile? voucherFile}) onAddExpense;

  @override
  State<_AdminEntryPage> createState() => _AdminEntryPageState();
}

class _AdminEntryPageState extends State<_AdminEntryPage> {
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  XFile? _voucherFile;
  DateTime _date = DateTime(2026, 12, 6);
  int? _studentId;
  bool _isIncome = true;

  @override
  void initState() {
    super.initState();
    _studentId = widget.students.isEmpty ? null : widget.students.first.id;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030, 12, 31),
    );
    if (selectedDate != null) {
      setState(() => _date = selectedDate);
    }
  }

  Future<void> _pickVoucherImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() => _voucherFile = picked);
      }
    } catch (e) {
      _showMessage('Failed to pick image: $e');
    }
  }

  void _submit() {
    final amount = double.tryParse(
      _amountController.text.trim().replaceAll(',', ''),
    );
    final description = _descriptionController.text.trim();
    if (amount == null || amount <= 0) {
      _showMessage('Enter a valid amount greater than zero.');
      return;
    }
    if (description.isEmpty) {
      _showMessage('Enter a description.');
      return;
    }

    if (_isIncome) {
      final studentId = _studentId;
      if (studentId == null) {
        _showMessage('Select a student for this income.');
        return;
      }
      widget.onAddIncome(
        MockIncome(
          studentId: studentId,
          date: _date,
          amount: amount,
          description: description,
        ),
      );
    } else {
      widget.onAddExpense(
        MockExpense(
          date: _date,
          amount: amount,
          description: description,
          voucherImage: _voucherFile?.path,
        ),
        voucherFile: _voucherFile,
      );
    }

    setState(() {
      _amountController.clear();
      _descriptionController.clear();
      _voucherFile = null;
      _date = DateTime(2026, 12, 6);
    });
    _showMessage(_isIncome ? 'Income added.' : 'Expense added.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final title = _isIncome ? 'Add income' : 'Add expense';
    return _PageScroll(
      children: [
        const _PageHeading(
          eyebrow: 'FUND TRANSACTIONS',
          title: 'Income & expenses',
          subtitle: 'Record contributions and fund spending.',
        ),
        SegmentedButton<bool>(
          key: const Key('entry-type-selector'),
          segments: const [
            ButtonSegment(
              value: true,
              label: Text('Income'),
              icon: Icon(Icons.south_west_rounded),
            ),
            ButtonSegment(
              value: false,
              label: Text('Expense'),
              icon: Icon(Icons.north_east_rounded),
            ),
          ],
          selected: {_isIncome},
          showSelectedIcon: false,
          onSelectionChanged: (selection) {
            setState(() {
              _isIncome = selection.first;
              _amountController.clear();
              _descriptionController.clear();
            });
          },
        ),
        const SizedBox(height: 14),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle(title: title),
              const SizedBox(height: 18),
              if (_isIncome) ...[
                const _FieldLabel('Student'),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  key: const Key('income-student-dropdown'),
                  initialValue: _studentId,
                  isExpanded: true,
                  decoration: _fieldDecoration(hint: 'Select a student'),
                  items: [
                    for (final student in widget.students)
                      DropdownMenuItem(
                        value: student.id,
                        child: Text('${student.name} · ${student.rollNo}'),
                      ),
                  ],
                  onChanged: (studentId) {
                    if (studentId != null) {
                      setState(() => _studentId = studentId);
                    }
                  },
                ),
                const SizedBox(height: 16),
              ],
              const _FieldLabel('Date'),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('entry-date-picker'),
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    '${_date.day.toString().padLeft(2, '0')} '
                    '${_monthName(_date.month)} ${_date.year}',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ink,
                    backgroundColor: Colors.white,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 15,
                    ),
                    side: const BorderSide(color: Color(0xFFE8E8E8)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const _FieldLabel('Amount (MMK)'),
              const SizedBox(height: 8),
              TextField(
                key: const Key('entry-amount-field'),
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _fieldDecoration(
                  hint: 'Enter amount',
                  prefixIcon: Icons.payments_outlined,
                ),
              ),
              const SizedBox(height: 16),
              const _FieldLabel('Description'),
              const SizedBox(height: 8),
              TextField(
                key: const Key('entry-description-field'),
                controller: _descriptionController,
                minLines: 2,
                maxLines: 4,
                decoration: _fieldDecoration(
                  hint: _isIncome
                      ? 'e.g. Monthly contribution'
                      : 'e.g. Class event supplies',
                ),
              ),
              if (!_isIncome) ...[
                const SizedBox(height: 16),
                const _FieldLabel('Voucher image (optional)'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('pick-voucher-button'),
                        onPressed: _pickVoucherImage,
                        icon: const Icon(Icons.image_outlined),
                        label: Text(_voucherFile == null
                            ? 'Choose voucher image'
                            : _voucherFile!.name.split('/').last),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                    if (_voucherFile != null) ...[
                      const SizedBox(width: 8),
                      _PrimaryButton(
                        key: const Key('remove-voucher-button'),
                        label: 'Remove',
                        icon: Icons.close,
                        onPressed: () => setState(() => _voucherFile = null),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Voucher receipt image for this expense.',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ],
              const SizedBox(height: 20),
              _PrimaryButton(
                key: Key(
                  _isIncome ? 'add-income-button' : 'add-expense-button',
                ),
                label: title,
                icon: Icons.add_rounded,
                onPressed: _submit,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _SectionTitle(
          title: _isIncome ? 'Recent income' : 'Recent expenses',
          trailing: _isIncome
              ? '${widget.incomes.length} entries'
              : '${widget.expenses.length} entries',
        ),
        const SizedBox(height: 12),
        if (_isIncome)
          for (final income in widget.incomes.reversed.take(4)) ...[
            _RecentIncomeCard(income: income, students: widget.students),
            const SizedBox(height: 10),
          ]
        else
          for (final expense in widget.expenses.reversed.take(4)) ...[
            _RecentExpenseCard(expense: expense),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _RecentIncomeCard extends StatelessWidget {
  const _RecentIncomeCard({required this.income, required this.students});

  final MockIncome income;
  final List<MockStudent> students;

  @override
  Widget build(BuildContext context) {
    final student = students.firstWhere(
      (item) => item.id == income.studentId,
      orElse: () => students.first,
    );
    return _Panel(
      child: Row(
        children: [
          const Icon(Icons.south_west_rounded, color: _ink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  income.description,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${student.name} · ${_shortDate(income.date)}',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            '+ ${_money(income.amount)}',
            style: const TextStyle(
              color: Color(0xFF477316),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentExpenseCard extends StatelessWidget {
  const _RecentExpenseCard({required this.expense});

  final MockExpense expense;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          const Icon(Icons.north_east_rounded, color: _ink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.description,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_shortDate(expense.date)}'
                  '${expense.voucherImage == null ? '' : ' · Voucher attached'}',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            '- ${_money(expense.amount)}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
