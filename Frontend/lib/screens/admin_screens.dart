part of '../app.dart';

class _AdminOverview extends StatelessWidget {
  const _AdminOverview({required this.students, required this.messages});

  final List<MockStudent> students;
  final List<MockMessage> messages;

  @override
  Widget build(BuildContext context) {
    final totalPaid = students.fold<double>(0, (sum, s) => sum + s.paid);
    final totalBalance = students.fold<double>(0, (sum, s) => sum + s.balance);
    final now = DateTime.now();
    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
      'Sunday',
    ];
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June', 'July',
      'August', 'September', 'October', 'November', 'December',
    ];
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
        ? 'Good afternoon'
        : 'Good evening';

    return _PageScroll(
      children: [
        _PageHeading(
          eyebrow:
              '${weekdays[now.weekday - 1].toUpperCase()}, ${now.day} ${months[now.month - 1].toUpperCase()} ${now.year}',
          title: '$greeting, Admin',
          subtitle: 'Here is your student fund at a glance.',
        ),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'Total income',
                amount: _money(totalPaid),
                icon: Icons.south_west_rounded,
                accent: _lime,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                title: 'Remaining',
                amount: _money(totalBalance),
                icon: Icons.account_balance_wallet_outlined,
                accent: const Color(0xFFE9E9F0),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'Students',
                amount: '${students.length}',
                icon: Icons.people_alt_outlined,
                accent: const Color(0xFFE9E9F0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                title: 'Requests sent',
                amount: '${messages.length}',
                icon: Icons.mark_email_unread_outlined,
                accent: _lime,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _SectionTitle(
          title: 'Recent activity',
          trailing: '${students.length} students',
        ),
        const SizedBox(height: 12),
        _Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var index = 0; index < students.length && index < 4; index++)
                _StudentActivityRow(
                  student: students[index],
                  showDivider: index < students.length - 1 && index < 3,
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _InfoBanner(
          icon: Icons.tips_and_updates_outlined,
          title: 'Keep everyone in the loop',
          subtitle: 'Send a request to one student or your whole class.',
        ),
      ],
    );
  }
}

class _StudentDirectory extends StatelessWidget {
  const _StudentDirectory({
    required this.students,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.groups,
    required this.onAdd,
    required this.onUpdate,
    required this.onDelete,
    required this.onCreateGroup,
    required this.onUpdateGroup,
    required this.onDeleteGroup,
  });

  final List<MockStudent> students;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final List<MockGroup> groups;
  final Future<bool> Function({
    required String name,
    required String rollNo,
    required double balance,
    required double paid,
    String? password,
  })
  onAdd;
  final Future<bool> Function(
    MockStudent student, {
    required String name,
    required String rollNo,
    required double balance,
    required double paid,
  })
  onUpdate;
  final ValueChanged<MockStudent> onDelete;
  final Future<bool> Function({
    required String name,
    String? description,
    required List<int> studentIds,
  })
  onCreateGroup;
  final Future<bool> Function(
    MockGroup group, {
    required String name,
    String? description,
    required List<int> studentIds,
  })
  onUpdateGroup;
  final ValueChanged<MockGroup> onDeleteGroup;

  Future<void> _openForm(BuildContext context, {MockStudent? student}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _StudentFormSheet(
        student: student,
        onSave: ({
          required String name,
          required String rollNo,
          required double balance,
          required double paid,
          String? password,
        }) => student == null
            ? onAdd(
                name: name,
                rollNo: rollNo,
                balance: balance,
                paid: paid,
                password: password,
              )
            : onUpdate(
                student,
                name: name,
                rollNo: rollNo,
                balance: balance,
                paid: paid,
              ),
      ),
    );
  }

  Future<void> _openGroupForm(BuildContext context, {MockGroup? group}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _GroupFormSheet(
        group: group,
        students: students,
        onSave: ({
          required String name,
          String? description,
          required List<int> studentIds,
        }) => group == null
            ? onCreateGroup(
                name: name,
                description: description,
                studentIds: studentIds,
              )
            : onUpdateGroup(
                group,
                name: name,
                description: description,
                studentIds: studentIds,
              ),
      ),
    );
  }

  Future<void> _confirmDeleteGroup(BuildContext context, MockGroup group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete group "${group.name}"?'),
        content: const Text(
          'This deletes the group only. The students in it stay '
          'registered and keep their contribution records.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC62828)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) onDeleteGroup(group);
  }

  Future<void> _confirmDelete(BuildContext context, MockStudent student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${student.name}?'),
        content: const Text(
          'This deletes the student, their login account and their '
          'contribution records. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC62828)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) onDelete(student);
  }

  @override
  Widget build(BuildContext context) {
    return _PageScroll(
      children: [
        const _PageHeading(
          eyebrow: 'CLASS ROSTER',
          title: 'Students',
          subtitle: 'Review student accounts and balances.',
        ),
        _StudentSearchField(
          initialValue: searchQuery,
          onChanged: onSearchChanged,
        ),
        const SizedBox(height: 12),
        _PrimaryButton(
          key: const Key('add-student-button'),
          label: 'Add student',
          icon: Icons.person_add_alt_rounded,
          onPressed: () => _openForm(context),
        ),
        const SizedBox(height: 14),
        if (students.isEmpty)
          const _Panel(
            child: _EmptyState(
              icon: Icons.people_alt_outlined,
              title: 'No students yet',
              subtitle: 'Add your first student to get started.',
            ),
          ),
        _Panel(
          child: Row(
            children: [
              const Icon(Icons.groups_2_outlined, color: _ink),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${students.length} registered students',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const _StatusTag(label: 'ACTIVE'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final student in students) ...[
          _Panel(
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        student.rollNo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                      if (student.hasResponded && student.response != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Response: ${student.response}',
                          style: const TextStyle(
                            color: Color(0xFF2E7D32),
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _money(student.balance),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'REMAINING',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 9,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: student.hasResponded
                        ? const Color(0xFFE8F5E9)
                        : const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    student.hasResponded ? 'Responded' : 'Pending',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: student.hasResponded
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFFC62828),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  key: Key('student-menu-${student.id}'),
                  tooltip: 'Student actions',
                  icon: const Icon(Icons.more_vert, color: _ink, size: 20),
                  onSelected: (action) {
                    if (action == 'edit') {
                      _openForm(context, student: student);
                    } else if (action == 'delete') {
                      _confirmDelete(context, student);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: Color(0xFFC62828)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 16),
        const _PageHeading(
          eyebrow: 'STUDENT GROUPS',
          title: 'Groups',
          subtitle: 'Group students together. The group list is also visible to students.',
        ),
        _PrimaryButton(
          key: const Key('add-group-button'),
          label: 'Create group',
          icon: Icons.group_add_outlined,
          onPressed: () => _openGroupForm(context),
        ),
        const SizedBox(height: 14),
        if (groups.isEmpty)
          const _Panel(
            child: _EmptyState(
              icon: Icons.groups_2_outlined,
              title: 'No groups yet',
              subtitle: 'Create your first group to organise students.',
            ),
          ),
        for (final group in groups) ...[
          _Panel(
            child: Row(
              children: [
                const Icon(Icons.groups_outlined, color: _ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${group.members.length} '
                        '${group.members.length == 1 ? 'member' : 'members'} · '
                        '${group.members.map((m) => m.name).join(', ')}',
                        style: const TextStyle(color: _muted, fontSize: 12),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (group.description != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          group.description!,
                          style: const TextStyle(color: _muted, fontSize: 11),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _money(group.totalContributed),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'CONTRIBUTED',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 9,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                PopupMenuButton<String>(
                  key: Key('group-menu-${group.id}'),
                  tooltip: 'Group actions',
                  icon: const Icon(Icons.more_vert, color: _ink, size: 20),
                  onSelected: (action) {
                    if (action == 'edit') {
                      _openGroupForm(context, group: group);
                    } else if (action == 'delete') {
                      _confirmDeleteGroup(context, group);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: Color(0xFFC62828)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Add / edit student form, shown as a bottom sheet from [_StudentDirectory].
/// Creating a student also creates their login account on the server:
/// the roll number is the username, and the password defaults to 123456
/// when the admin leaves the password field empty.
class _StudentFormSheet extends StatefulWidget {
  const _StudentFormSheet({required this.student, required this.onSave});

  final MockStudent? student;
  final Future<bool> Function({
    required String name,
    required String rollNo,
    required double balance,
    required double paid,
    String? password,
  })
  onSave;

  @override
  State<_StudentFormSheet> createState() => _StudentFormSheetState();
}

class _StudentFormSheetState extends State<_StudentFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _rollNoController;
  late final TextEditingController _balanceController;
  late final TextEditingController _paidController;
  late final TextEditingController _passwordController;
  String? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final student = widget.student;
    _nameController = TextEditingController(text: student?.name ?? '');
    _rollNoController = TextEditingController(text: student?.rollNo ?? '');
    _balanceController = TextEditingController(
      text: student == null ? '' : student.balance.toStringAsFixed(0),
    );
    _paidController = TextEditingController(
      text: student == null ? '' : student.paid.toStringAsFixed(0),
    );
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _rollNoController.dispose();
    _balanceController.dispose();
    _paidController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  double? _parseAmount(String text) {
    if (text.trim().isEmpty) return 0;
    final value = double.tryParse(text.trim().replaceAll(',', ''));
    return value != null && value >= 0 ? value : null;
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final name = _nameController.text.trim();
    final rollNo = _rollNoController.text.trim();
    final balance = _parseAmount(_balanceController.text);
    final paid = _parseAmount(_paidController.text);
    final password = _passwordController.text;
    if (name.isEmpty || rollNo.isEmpty) {
      setState(() => _error = 'Enter a name and a roll number.');
      return;
    }
    if (balance == null || paid == null) {
      setState(() => _error = 'Balance and paid must be 0 or more.');
      return;
    }
    if (widget.student == null && password.isNotEmpty && password.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.');
      return;
    }
    setState(() {
      _error = null;
      _isSaving = true;
    });
    final saved = await widget.onSave(
      name: name,
      rollNo: rollNo,
      balance: balance,
      paid: paid,
      password: password.isEmpty ? null : password,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (saved) Navigator.pop(context);
    // On failure the state layer already showed the server error, and
    // the sheet stays open so the admin can fix the values.
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.student != null;
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: _canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEdit
                          ? 'Edit ${widget.student!.name}'
                          : 'Add student',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _LabeledField(
                label: 'Name',
                controller: _nameController,
                hint: 'e.g. Aye Chan',
                prefixIcon: Icons.person_outline_rounded,
                fieldKey: const Key('student-form-name-field'),
              ),
              const SizedBox(height: 16),
              _LabeledField(
                label: 'Roll number',
                controller: _rollNoController,
                hint: 'e.g. STU-006',
                prefixIcon: Icons.badge_outlined,
                fieldKey: const Key('student-form-roll-field'),
              ),
              const SizedBox(height: 16),
              _LabeledField(
                label: 'Balance (MMK)',
                controller: _balanceController,
                hint: '0',
                prefixIcon: Icons.account_balance_wallet_outlined,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                fieldKey: const Key('student-form-balance-field'),
              ),
              const SizedBox(height: 16),
              _LabeledField(
                label: 'Paid (MMK)',
                controller: _paidController,
                hint: '0',
                prefixIcon: Icons.payments_outlined,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                fieldKey: const Key('student-form-paid-field'),
              ),
              if (!isEdit) ...[
                const SizedBox(height: 16),
                _LabeledField(
                  label: 'Password (optional)',
                  controller: _passwordController,
                  hint: 'Leave empty for default 123456',
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: true,
                  fieldKey: const Key('student-form-password-field'),
                ),
                const SizedBox(height: 6),
                const Text(
                  'The new student signs in with the roll number as '
                  'username. Tell them the password and ask them to '
                  'change it after first sign-in.',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Color(0xFFC62828))),
              ],
              const SizedBox(height: 20),
              _PrimaryButton(
                key: Key(
                  isEdit ? 'save-student-button' : 'add-student-save-button',
                ),
                label: _isSaving
                    ? 'Saving...'
                    : isEdit
                    ? 'Save changes'
                    : 'Add student',
                icon: Icons.check_rounded,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Search box for the student directory. Keeps its own controller so
/// typing does not lose the cursor when the parent rebuilds on each keystroke.
class _StudentSearchField extends StatefulWidget {
  const _StudentSearchField({
    required this.initialValue,
    required this.onChanged,
  });

  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  State<_StudentSearchField> createState() => _StudentSearchFieldState();
}

class _StudentSearchFieldState extends State<_StudentSearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('student-search-field'),
      controller: _controller,
      decoration: _fieldDecoration(hint: 'Search by name or roll number'),
      onChanged: widget.onChanged,
    );
  }
}

/// Bottom sheet for creating / editing a group: name, optional
/// description, and a checklist of students to include.
class _GroupFormSheet extends StatefulWidget {
  const _GroupFormSheet({
    required this.group,
    required this.students,
    required this.onSave,
  });

  final MockGroup? group;
  final List<MockStudent> students;
  final Future<bool> Function({
    required String name,
    String? description,
    required List<int> studentIds,
  })
  onSave;

  @override
  State<_GroupFormSheet> createState() => _GroupFormSheetState();
}

class _GroupFormSheetState extends State<_GroupFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final Set<int> _selectedIds;
  String? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final group = widget.group;
    _nameController = TextEditingController(text: group?.name ?? '');
    _descriptionController = TextEditingController(
      text: group?.description ?? '',
    );
    _selectedIds = group?.members.map((m) => m.id).toSet() ?? <int>{};
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a group name.');
      return;
    }
    setState(() => _isSaving = true);
    final ok = await widget.onSave(
      name: name,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      studentIds: _selectedIds.toList(),
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _error = 'Could not save the group. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.group != null;
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: _canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEdit ? 'Edit group' : 'Create group',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _LabeledField(
                key: const Key('group-form-name-field'),
                label: 'Group name',
                controller: _nameController,
                hint: 'e.g. Group A',
              ),
              const SizedBox(height: 12),
              _LabeledField(
                key: const Key('group-form-description-field'),
                label: 'Description (optional)',
                controller: _descriptionController,
                hint: 'e.g. Morning class students',
              ),
              const SizedBox(height: 16),
              const Text(
                'Members',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              if (widget.students.isEmpty)
                const Text(
                  'No students yet. Add students first.',
                  style: TextStyle(color: _muted, fontSize: 12),
                )
              else
                for (final student in widget.students)
                  CheckboxListTile(
                    key: Key('group-member-${student.id}'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(student.name),
                    subtitle: Text(student.rollNo),
                    value: _selectedIds.contains(student.id),
                    onChanged: (selected) {
                      setState(() {
                        if (selected == true) {
                          _selectedIds.add(student.id);
                        } else {
                          _selectedIds.remove(student.id);
                        }
                      });
                    },
                  ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: Color(0xFFC62828))),
              ],
              const SizedBox(height: 16),
              _PrimaryButton(
                key: Key(
                  isEdit ? 'save-group-button' : 'add-group-save-button',
                ),
                label: _isSaving
                    ? 'Saving...'
                    : isEdit
                    ? 'Save changes'
                    : 'Create group',
                icon: Icons.check_rounded,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BroadcastPage extends StatelessWidget {
  const _BroadcastPage({
    required this.students,
    required this.selectedStudentIds,
    required this.controller,
    required this.onSelectionChanged,
    required this.onSelectAll,
    required this.onSend,
  });

  final List<MockStudent> students;
  final Set<int> selectedStudentIds;
  final TextEditingController controller;
  final void Function(int id, bool selected) onSelectionChanged;
  final ValueChanged<bool> onSelectAll;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final allSelected = selectedStudentIds.length == students.length;
    return _PageScroll(
      children: [
        const _PageHeading(
          eyebrow: 'STUDENT COMMUNICATION',
          title: 'Send a request',
          subtitle: 'Choose who receives your message.',
        ),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('Message'),
              const SizedBox(height: 8),
              TextField(
                key: const Key('broadcast-message-field'),
                controller: controller,
                minLines: 4,
                maxLines: 6,
                decoration: _fieldDecoration(
                  hint: 'Write a request or announcement...',
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Send to students',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onSelectAll(!allSelected),
                    child: Text(allSelected ? 'Clear all' : 'Select all'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              for (final student in students)
                CheckboxListTile(
                  key: Key('student-recipient-${student.id}'),
                  contentPadding: EdgeInsets.zero,
                  value: selectedStudentIds.contains(student.id),
                  activeColor: _ink,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    student.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    student.rollNo,
                    style: const TextStyle(fontSize: 11, color: _muted),
                  ),
                  onChanged: (value) =>
                      onSelectionChanged(student.id, value ?? false),
                ),
              const SizedBox(height: 14),
              _PrimaryButton(
                label: 'Send to ${selectedStudentIds.length} students',
                icon: Icons.send_rounded,
                onPressed: onSend,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AdminReportsPage extends StatelessWidget {
  const _AdminReportsPage({
    required this.statements,
    required this.selectedMonth,
    required this.selectedYear,
    required this.onMonthChanged,
    required this.onYearChanged,
    required this.onExportCsv,
  });

  final List<MockMonthlyStatement> statements;
  final int selectedMonth;
  final int selectedYear;
  final ValueChanged<int> onMonthChanged;
  final ValueChanged<int> onYearChanged;
  /// Downloads the selected month as CSV (only when a month is picked).
  final VoidCallback onExportCsv;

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
    final filteredStatements = statements
        .where(
          (statement) =>
              statement.date.year == selectedYear &&
              (selectedMonth == 0 || statement.date.month == selectedMonth),
        )
        .toList();
    final income = filteredStatements.fold<double>(
      0,
      (total, statement) => total + statement.incomeAmount,
    );
    final expenses = filteredStatements.fold<double>(
      0,
      (total, statement) => total + statement.expenseAmount,
    );
    final balance = filteredStatements.fold<double>(
      0,
      (total, statement) => total + statement.balance,
    );
    final remaining = filteredStatements.isEmpty
        ? 0.0
        : filteredStatements.last.totalRemaining;

    return _PageScroll(
      children: [
        const _PageHeading(
          eyebrow: 'FINANCIAL HISTORY',
          title: 'Reports & statements',
          subtitle: 'Browse income and expenses by month or year.',
        ),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('Filter period'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<int>(
                      key: const Key('report-month-dropdown'),
                      initialValue: selectedMonth,
                      isExpanded: true,
                      decoration: _fieldDecoration(hint: 'Month'),
                      items: [
                        const DropdownMenuItem(
                          value: 0,
                          child: Text('All months'),
                        ),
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
                      key: const Key('report-year-dropdown'),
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
              if (selectedMonth != 0) ...[
                const SizedBox(height: 12),
                _PrimaryButton(
                  key: const Key('export-csv-button'),
                  label: 'Export this month as CSV',
                  icon: Icons.download_outlined,
                  onPressed: onExportCsv,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'Income',
                amount: _money(income),
                icon: Icons.south_west_rounded,
                accent: _lime,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                title: 'Expenses',
                amount: _money(expenses),
                icon: Icons.north_east_rounded,
                accent: const Color(0xFFE9E9F0),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'Net balance',
                amount: _money(balance),
                icon: Icons.compare_arrows_rounded,
                accent: const Color(0xFFE9E9F0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                title: 'Total remaining',
                amount: _money(remaining),
                icon: Icons.account_balance_wallet_outlined,
                accent: _lime,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _SectionTitle(
          title: 'Monthly statements',
          trailing: '${filteredStatements.length} records',
        ),
        const SizedBox(height: 12),
        if (filteredStatements.isEmpty)
          const _Panel(
            child: _EmptyState(
              icon: Icons.calendar_month_outlined,
              title: 'No statements found',
              subtitle: 'Try selecting a different month or year.',
            ),
          )
        else
          for (final statement in filteredStatements.reversed) ...[
            _MonthlyStatementCard(statement: statement),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _MonthlyStatementCard extends StatelessWidget {
  const _MonthlyStatementCard({required this.statement});

  final MockMonthlyStatement statement;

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
    return _Panel(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_months[statement.date.month - 1]} ${statement.date.year}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(Icons.description_outlined, color: _muted, size: 19),
            ],
          ),
          const Divider(height: 22),
          _StatementAmountRow(
            label: 'Income',
            amount: _money(statement.incomeAmount),
          ),
          const SizedBox(height: 10),
          _StatementAmountRow(
            label: 'Expenses',
            amount: _money(statement.expenseAmount),
          ),
          const SizedBox(height: 10),
          _StatementAmountRow(
            label: 'Balance',
            amount: _money(statement.balance),
            emphasize: true,
          ),
          const SizedBox(height: 10),
          _StatementAmountRow(
            label: 'Total remaining',
            amount: _money(statement.totalRemaining),
          ),
        ],
      ),
    );
  }
}

class _StatementAmountRow extends StatelessWidget {
  const _StatementAmountRow({
    required this.label,
    required this.amount,
    this.emphasize = false,
  });

  final String label;
  final String amount;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: emphasize ? _ink : _muted,
      fontSize: 12,
      fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
    );

    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(amount, style: style),
      ],
    );
  }
}
