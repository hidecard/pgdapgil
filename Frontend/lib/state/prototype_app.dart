part of '../app.dart';

class PrototypeApp extends StatefulWidget {
  const PrototypeApp({super.key, this.apiService});

  /// Injectable API layer (see MyApp). Defaults to the real ApiService.
  final ApiService? apiService;

  @override
  State<PrototypeApp> createState() => _PrototypeAppState();
}

class _PrototypeAppState extends State<PrototypeApp> {
  late final ApiService _api;

  @override
  void initState() {
    super.initState();
    _api = widget.apiService ?? ApiService();
  }
  final _nameController = TextEditingController(text: 'STU-001');
  final _passwordController = TextEditingController(text: '123456');
  final _broadcastController = TextEditingController();
  final _replyController = TextEditingController();

  List<MockStudent> _students = [];
  List<MockMessage> _messages = [];
  List<MockIncome> _incomes = [];
  List<MockExpense> _expenses = [];
  List<MockMonthlyStatement> _monthlyStatements = [];
  // Student-side reports data (loaded for student logins, since the
  // admin-only /students and /incomes endpoints reject students):
  // every student with all-time totals, and this month's contributors.
  List<MockStudent> _allStudents = [];
  List<MockStudent> _monthlyStudents = [];
  List<MockIncome> _monthlyIncomes = [];
  double _monthlyTotalIncome = 0;
  // Admin-managed student groups; the list is visible to students too.
  List<MockGroup> _groups = [];

  PortalRole _role = PortalRole.student;
  MockStudent? _currentStudent;
  int _selectedTab = 0;
  int _selectedReportMonth = 0;
  int _selectedReportYear = 2026;
  String _studentSearchQuery = '';
  int _studentReportMonth = 12;
  int _studentReportYear = 2026;
  bool _isSignedIn = false;
  bool _isLoading = false;
  final _selectedStudentIds = <int>{1, 2, 3};

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    _broadcastController.dispose();
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final username = _nameController.text.trim();
    final password = _passwordController.text;
    if (username.isEmpty || password.isEmpty) {
      _showSnackBar('Enter your account and password.');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final data = await _api.post('/auth/login', {
        'username': username,
        'password': password,
      });
      print('Login response: $data');
      _api.setToken(data['token']);
      final user = data['user'];
      print('User data: $user');
      setState(() {
        _role = PortalRole.values.firstWhere(
          (r) => r.name == user['role'],
          orElse: () => PortalRole.student,
        );
        _isSignedIn = true;
        _selectedTab = 0;
      });
      if (_role == PortalRole.student) {
        await _loadStudentProfile();
      } else {
        await _loadDashboardData();
      }
    } catch (e, stack) {
      print('Login error: $e');
      print(stack);
      // ApiService throws Exception('message'); show the message itself,
      // not the 'Exception: ' prefix.
      _showSnackBar(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _signOut() {
    _api.clearToken();
    setState(() {
      _isSignedIn = false;
      _selectedTab = 0;
      _role = PortalRole.student;
      _currentStudent = null;
      _students = [];
      _messages = [];
      _incomes = [];
      _expenses = [];
      _monthlyStatements = [];
      _allStudents = [];
      _monthlyStudents = [];
      _monthlyIncomes = [];
      _monthlyTotalIncome = 0;
      _groups = [];
      _replyController.clear();
    });
  }

  Future<void> _loadDashboardData() async {
    try {
      // The five lists are independent, so fetch them in parallel instead
      // of one after another (the old version took ~5 round-trips).
      final results = await Future.wait([
        _api.get('/students'),
        _api.get('/incomes'),
        _api.get('/expenses'),
        _api.get('/messages'),
        _api.get('/reports'),
        _loadGroups(),
      ]);
      final studentsData = results[0] as Map<String, dynamic>;
      _students = (studentsData['students'] as List? ?? [])
          .map((e) => MockStudent(
                id: (e['id'] as num?)?.toInt() ?? 0,
                name: e['name'] as String? ?? '',
                rollNo: e['roll_no'] as String? ?? '',
                balance: (e['balance'] as num?)?.toDouble() ?? 0.0,
                paid: (e['paid'] as num?)?.toDouble() ?? 0.0,
              )
              ..hasResponded = (e['has_responded'] as bool?) ?? false
              ..response = e['response'] as String?)
          .toList();

      final incomesData = results[1] as Map<String, dynamic>;
      _incomes = (incomesData['incomes'] as List? ?? [])
          .map((e) => MockIncome(
                studentId: (e['student_id'] as num?)?.toInt() ?? 0,
                date: DateTime.tryParse(e['date'] as String? ?? '') ?? DateTime.now(),
                amount: (e['amount'] as num?)?.toDouble() ?? 0.0,
                description: e['description'] as String? ?? '',
              ))
          .toList();

      final expensesData = results[2] as Map<String, dynamic>;
      _expenses = (expensesData['expenses'] as List? ?? [])
          .map((e) => MockExpense(
                date: DateTime.tryParse(e['date'] as String? ?? '') ?? DateTime.now(),
                amount: (e['amount'] as num?)?.toDouble() ?? 0.0,
                description: e['description'] as String? ?? '',
                voucherImage: e['voucher_image'] as String?,
              ))
          .toList();

      final messagesData = results[3] as Map<String, dynamic>;
      _messages = (messagesData['messages'] as List? ?? [])
          .map((e) => MockMessage(
                id: (e['id'] as num?)?.toInt() ?? 0,
                text: e['text'] as String? ?? '',
                date: DateTime.tryParse(e['created_at'] as String? ?? '') ?? DateTime.now(),
                studentIds: (e['student_ids'] as List? ?? []).cast<int>().toSet(),
              ))
          .toList();

      final statementsData = results[4] as Map<String, dynamic>;
      _monthlyStatements = (statementsData['statements'] as List? ?? [])
          .map((e) => MockMonthlyStatement(
                date: DateTime(
                  (e['year'] as num?)?.toInt() ?? DateTime.now().year,
                  (e['month'] as num?)?.toInt() ?? 1,
                ),
                incomeAmount: (e['income_amount'] as num?)?.toDouble() ?? 0.0,
                expenseAmount: (e['expense_amount'] as num?)?.toDouble() ?? 0.0,
                balance: (e['balance'] as num?)?.toDouble() ?? 0.0,
                totalRemaining: (e['total_remaining'] as num?)?.toDouble() ?? 0.0,
              ))
          .toList();

      if (mounted) setState(() {});
    } catch (e, stack) {
      print('Dashboard load error: $e');
      print(stack);
      _showSnackBar('Failed to load data: $e');
    }
  }

  Future<void> _loadStudentProfile() async {
    try {
      await _api.get('/auth/me');
      final studentData = await _api.get('/students/me');
      final s = studentData['student'] as Map<String, dynamic>? ?? {};
      _currentStudent = MockStudent(
        id: (s['id'] as num?)?.toInt() ?? 0,
        name: s['name'] as String? ?? '',
        rollNo: s['roll_no'] as String? ?? '',
        balance: (s['balance'] as num?)?.toDouble() ?? 0.0,
        paid: (s['paid'] as num?)?.toDouble() ?? 0.0,
      )
      ..hasResponded = (s['has_responded'] as bool?) ?? false
      ..response = s['response'] as String?;

      final studentId = _currentStudent!.id;
      // The remaining loads are independent, so fetch them in parallel
      // instead of one after another.
      await Future.wait([
        _loadStudentMessages(studentId),
        _loadOwnIncomes(studentId),
        _loadAllStudents(),
        _loadStudentContributions(),
        _loadGroups(),
      ]);

      if (mounted) setState(() {});
    } catch (e, stack) {
      print('Profile load error: $e');
      print(stack);
      _showSnackBar('Failed to load profile: $e');
    }
  }

  Future<void> _loadStudentMessages(int studentId) async {
    final messagesData = await _api.get('/messages');
    _messages = (messagesData['messages'] as List? ?? [])
        .map((e) => MockMessage(
              id: (e['id'] as num?)?.toInt() ?? 0,
              text: e['text'] as String? ?? '',
              date: DateTime.tryParse(e['created_at'] as String? ?? '') ?? DateTime.now(),
              studentIds: (e['student_ids'] as List? ?? []).cast<int>().toSet(),
            ))
        .where((m) => m.studentIds.contains(studentId))
        .toList();
  }

  /// The student's own contributions: this fills Home ("This month"
  /// and "Recent transactions"), which used to stay empty because
  /// /incomes is admin-only.
  Future<void> _loadOwnIncomes(int studentId) async {
    final ownIncomesData = await _api.get('/incomes/mine');
    _incomes = (ownIncomesData['incomes'] as List? ?? [])
        .map((e) => MockIncome(
              studentId: (e['student_id'] as num?)?.toInt() ?? studentId,
              date: DateTime.tryParse(e['date'] as String? ?? '') ?? DateTime.now(),
              amount: (e['amount'] as num?)?.toDouble() ?? 0.0,
              description: e['description'] as String? ?? '',
            ))
        .toList();
  }

  /// All students with all-time totals, for the Reports page.
  Future<void> _loadAllStudents() async {
    final allStudentsData = await _api.get('/reports/all-students');
    _allStudents = (allStudentsData['students'] as List? ?? [])
        .map((e) => MockStudent(
              id: (e['id'] as num?)?.toInt() ?? 0,
              name: e['name'] as String? ?? '',
              rollNo: e['roll_no'] as String? ?? '',
              balance: 0,
              paid: (e['total'] as num?)?.toDouble() ?? 0.0,
            )
            ..contributionCount =
                (e['contribution_count'] as num?)?.toInt() ?? 0)
        .toList();
  }

  /// Download the selected report month as CSV and show it in a dialog
  /// the admin can copy from (no file plugin needed).
  Future<void> _exportMonthlyCsv() async {
    if (_selectedReportMonth == 0) return;
    try {
      final csv = await _api.getText(
        '/reports/export?month=$_selectedReportMonth&year=$_selectedReportYear',
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Monthly CSV'),
          content: SingleChildScrollView(
            child: SelectableText(csv),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: csv));
                Navigator.pop(context);
                _showSnackBar('CSV copied to clipboard.');
              },
              child: const Text('Copy'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      _showSnackBar(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  /// Group list, visible to both admin and students.
  Future<void> _loadGroups() async {
    try {
      final data = await _api.get('/groups');
      _groups = (data['groups'] as List? ?? [])
          .map((e) => _parseGroup(e as Map<String, dynamic>))
          .toList();
      if (mounted) setState(() {});
    } catch (e, stack) {
      print('Groups load error: $e');
      print(stack);
    }
  }

  MockGroup _parseGroup(Map<String, dynamic> e) {
    return MockGroup(
      id: (e['id'] as num?)?.toInt() ?? 0,
      name: e['name'] as String? ?? '',
      description: (e['description'] as String?)?.isEmpty ?? true
          ? null
          : e['description'] as String?,
      members: ((e['members'] as List? ?? [])
          .map((m) => MockStudent(
                id: (m['id'] as num?)?.toInt() ?? 0,
                name: m['name'] as String? ?? '',
                rollNo: m['roll_no'] as String? ?? '',
                balance: 0,
                paid: (m['total_paid'] as num?)?.toDouble() ?? 0.0,
              ))
          .toList()),
      totalContributed: (e['total_contributed'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Future<bool> _createGroup({
    required String name,
    String? description,
    required List<int> studentIds,
  }) async {
    try {
      await _api.post('/groups', {
        'name': name,
        'description': description ?? '',
        'student_ids': studentIds,
      });
      await _loadGroups();
      return true;
    } catch (e) {
      _showSnackBar(e.toString());
      return false;
    }
  }

  Future<bool> _updateGroup(
    MockGroup group, {
    required String name,
    String? description,
    required List<int> studentIds,
  }) async {
    try {
      await _api.put('/groups/${group.id}', {
        'name': name,
        'description': description ?? '',
        'student_ids': studentIds,
      });
      await _loadGroups();
      return true;
    } catch (e) {
      _showSnackBar(e.toString());
      return false;
    }
  }

  Future<void> _deleteGroup(MockGroup group) async {
    try {
      await _api.delete('/groups/${group.id}');
      await _loadGroups();
      _showSnackBar('Group "${group.name}" deleted.');
    } catch (e) {
      _showSnackBar(e.toString());
    }
  }

  /// Monthly contributions for the student Reports page, for the
  /// currently selected month/year. Called on login and whenever the
  /// student changes the month or year filter.
  Future<void> _loadStudentContributions() async {
    try {
      final data = await _api.get(
        '/reports/student-contributions?month=$_studentReportMonth&year=$_studentReportYear',
      );
      _monthlyTotalIncome =
          (data['total_income'] as num?)?.toDouble() ?? 0.0;
      _monthlyStudents = [];
      _monthlyIncomes = [];
      for (final e in (data['students'] as List? ?? [])) {
        final student = MockStudent(
          id: (e['id'] as num?)?.toInt() ?? 0,
          name: e['name'] as String? ?? '',
          rollNo: e['roll_no'] as String? ?? '',
          balance: 0,
          paid: (e['total'] as num?)?.toDouble() ?? 0.0,
        )..contributionCount =
            (e['contribution_count'] as num?)?.toInt() ?? 0;
        _monthlyStudents.add(student);
        for (final inc in (e['incomes'] as List? ?? [])) {
          _monthlyIncomes.add(MockIncome(
            studentId: student.id,
            date: DateTime.tryParse(inc['date'] as String? ?? '') ?? DateTime.now(),
            amount: (inc['amount'] as num?)?.toDouble() ?? 0.0,
            description: inc['description'] as String? ?? '',
          ));
        }
      }
      if (mounted) setState(() {});
    } catch (e, stack) {
      print('Contributions load error: $e');
      print(stack);
      _showSnackBar('Failed to load contributions: $e');
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _sendBroadcast() async {
    final message = _broadcastController.text.trim();
    if (message.isEmpty) {
      _showSnackBar('Write a message before sending.');
      return;
    }
    if (_selectedStudentIds.isEmpty) {
      _showSnackBar('Select at least one student.');
      return;
    }
    try {
      await _api.post('/messages', {
        'text': message,
        'student_ids': _selectedStudentIds.toList(),
      });
      _broadcastController.clear();
      await _loadDashboardData();
      _showSnackBar('Message sent to ${_selectedStudentIds.length} student(s).');
    } catch (e) {
      _showSnackBar(e.toString());
    }
  }

  Future<void> _sendStudentResponse() async {
    final student = _currentStudent;
    final response = _replyController.text.trim();
    if (student == null) return;
    if (response.isEmpty) {
      _showSnackBar('Write a response before sending.');
      return;
    }
    try {
      // Reuse the messages already loaded for this student instead of
      // fetching them again just to find the message id.
      final mine = _messages
          .where((m) => m.studentIds.contains(student.id))
          .toList();
      if (mine.isEmpty || mine.first.id == 0) {
        _showSnackBar('No message to respond to.');
        return;
      }
      await _api.post('/messages/${mine.first.id}/response', {
        'response': response,
      });
      _replyController.clear();
      await _loadStudentProfile();
      _showSnackBar('Your response has been sent.');
    } catch (e, stack) {
      print('Send response error: $e');
      print(stack);
      _showSnackBar(e.toString());
    }
  }

  Future<void> _addIncome(MockIncome income) async {
    try {
      await _api.post('/incomes', {
        'student_id': income.studentId,
        'date': income.date.toIso8601String().substring(0, 10),
        'amount': income.amount,
        'description': income.description,
      });
      await _loadDashboardData();
    } catch (e) {
      _showSnackBar(e.toString());
    }
  }

  Future<void> _addExpense(MockExpense expense, {XFile? voucherFile}) async {
    try {
      await _api.postMultipart(
        '/expenses',
        fields: {
          'date': expense.date.toIso8601String().substring(0, 10),
          'amount': expense.amount.toString(),
          'description': expense.description,
        },
        fileFieldName: 'voucher_image',
        file: voucherFile,
      );
      await _loadDashboardData();
    } catch (e) {
      _showSnackBar(e.toString());
    }
  }

  /// Admin student CRUD. Returns true when the server accepted the change,
  /// so the form sheet knows whether to close itself.
  Future<bool> _addStudent({
    required String name,
    required String rollNo,
    required double balance,
    required double paid,
    String? password,
  }) async {
    try {
      final body = <String, dynamic>{
        'name': name,
        'roll_no': rollNo,
        'balance': balance,
        'paid': paid,
      };
      if (password != null && password.isNotEmpty) {
        body['password'] = password;
      }
      await _api.post('/students', body);
      await _loadDashboardData();
      _showSnackBar(
        'Student added. Login username is $rollNo (default password 123456).',
      );
      return true;
    } catch (e) {
      _showSnackBar(e.toString());
      return false;
    }
  }

  Future<bool> _updateStudent(
    MockStudent student, {
    required String name,
    required String rollNo,
    required double balance,
    required double paid,
  }) async {
    try {
      await _api.put('/students/${student.id}', {
        'name': name,
        'roll_no': rollNo,
        'balance': balance,
        'paid': paid,
      });
      await _loadDashboardData();
      _showSnackBar('Student updated.');
      return true;
    } catch (e) {
      _showSnackBar(e.toString());
      return false;
    }
  }

  Future<void> _deleteStudent(MockStudent student) async {
    try {
      await _api.delete('/students/${student.id}');
      _selectedStudentIds.remove(student.id);
      await _loadDashboardData();
      _showSnackBar('${student.name} deleted.');
    } catch (e) {
      _showSnackBar(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isSignedIn) {
      return _LoginScreen(
        nameController: _nameController,
        passwordController: _passwordController,
        onSignIn: _signIn,
        isLoading: _isLoading,
      );
    }

    final isAdmin = _role == PortalRole.admin;
    final student = _currentStudent;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              roleLabel: isAdmin ? 'ADMIN PORTAL' : 'STUDENT PORTAL',
              onSignOut: _signOut,
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                      : _selectedTab == 0
                          ? isAdmin
                              ? _AdminOverview(
                                  students: _students,
                                  messages: _messages,
                                )
                              : student == null
                                  ? const Center(child: CircularProgressIndicator())
                                  : _StudentOverview(
                                  student: student,
                                  incomes: _incomes
                                      .where((i) => i.studentId == student.id)
                                      .toList(),
                                )
                      : isAdmin
                      ? _selectedTab == 1
                          ? _StudentDirectory(
                              students: _studentSearchQuery.isEmpty
                                  ? _students
                                  : _students
                                      .where(
                                        (s) =>
                                            s.name.toLowerCase().contains(
                                              _studentSearchQuery
                                                  .toLowerCase(),
                                            ) ||
                                            s.rollNo.toLowerCase().contains(
                                              _studentSearchQuery
                                                  .toLowerCase(),
                                            ),
                                      )
                                      .toList(),
                              searchQuery: _studentSearchQuery,
                              onSearchChanged: (query) => setState(
                                () => _studentSearchQuery = query,
                              ),
                              groups: _groups,
                              onAdd: _addStudent,
                              onUpdate: _updateStudent,
                              onDelete: _deleteStudent,
                              onCreateGroup: _createGroup,
                              onUpdateGroup: _updateGroup,
                              onDeleteGroup: _deleteGroup,
                            )
                          : _selectedTab == 2
                          ? _AdminReportsPage(
                              statements: _monthlyStatements,
                              selectedMonth: _selectedReportMonth,
                              selectedYear: _selectedReportYear,
                              onMonthChanged: (month) {
                                setState(() => _selectedReportMonth = month);
                              },
                              onYearChanged: (year) {
                                setState(() => _selectedReportYear = year);
                              },
                              onExportCsv: _exportMonthlyCsv,
                            )
                          : _selectedTab == 3
                          ? _AdminEntryPage(
                              students: _students,
                              incomes: _incomes,
                              expenses: _expenses,
                              onAddIncome: _addIncome,
                              onAddExpense: _addExpense,
                            )
                          : _BroadcastPage(
                              students: _students,
                              selectedStudentIds: _selectedStudentIds,
                              controller: _broadcastController,
                              onSelectionChanged: (id, selected) {
                                setState(() {
                                  if (selected) {
                                    _selectedStudentIds.add(id);
                                  } else {
                                    _selectedStudentIds.remove(id);
                                  }
                                });
                              },
                              onSelectAll: (selected) {
                                setState(() {
                                  if (selected) {
                                    _selectedStudentIds.addAll(
                                      _students.map((student) => student.id),
                                    );
                                  } else {
                                    _selectedStudentIds.clear();
                                  }
                                });
                              },
                              onSend: _sendBroadcast,
                            )
                      : _selectedTab == 1
                      ? student == null
                          ? const Center(child: CircularProgressIndicator())
                          : _StudentMessages(
                              student: student,
                              messages: _messages,
                              controller: _replyController,
                              onSend: _sendStudentResponse,
                            )
                      : _selectedTab == 2
                      ? student == null
                          ? const Center(child: CircularProgressIndicator())
                          : _StudentProfile(student: student)
                      : _StudentReportsPage(
                          students: _monthlyStudents,
                          incomes: _monthlyIncomes,
                          allStudents: _allStudents,
                          groups: _groups,
                          selectedMonth: _studentReportMonth,
                          selectedYear: _studentReportYear,
                          onMonthChanged: (month) {
                            setState(() => _studentReportMonth = month);
                            _loadStudentContributions();
                          },
                          onYearChanged: (year) {
                            setState(() => _studentReportYear = year);
                            _loadStudentContributions();
                          },
                        ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _FloatingBottomNav(
        isAdmin: isAdmin,
        selectedIndex: _selectedTab,
        onSelect: (index) => setState(() => _selectedTab = index),
      ),
    );
  }
}
