import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'backup.dart';
import 'goals.dart';
import 'home.dart';
import 'quick_add.dart';
import 'reminder.dart';
import 'wallet.dart';

const expenseCategories = [
  'Food',
  'Transportation',
  'Shopping',
  'Bills',
  'Entertainment',
  'Others',
];

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ExpenseTrackerApp());
}

/// What the form screen sends back to the dashboard.
typedef FormResult = ({Expense expense, bool delete});

// =====================================================
// APPLICATION
// =====================================================

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expense Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
        ),
        useMaterial3: true,
      ),
      home: const DashboardScreen(),
    );
  }
}

// =====================================================
// EXPENSE MODEL
// =====================================================

class Expense {
  final int? id;
  final String title;
  final double amount;
  final String category;
  final DateTime date;

  const Expense({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
  });

  Map<String, Object?> toMap() {
    return {
      'title': title,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
    };
  }

  factory Expense.fromMap(Map<String, Object?> map) {
    return Expense(
      id: map['id'] as int,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      category: map['category'] as String,
      date: DateTime.parse(map['date'] as String),
    );
  }
}

// =====================================================
// DATABASE SERVICE
// =====================================================

class ExpenseDatabase {
  ExpenseDatabase._();

  static final ExpenseDatabase instance = ExpenseDatabase._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    final databasePath = await getDatabasesPath();

    final fullPath = p.join(
      databasePath,
      'expense_tracker.db',
    );

    _database = await openDatabase(
      fullPath,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            date TEXT NOT NULL
          )
        ''');
        await _createTemplates(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createTemplates(db);
      },
    );

    return _database!;
  }

  Future<void> _createTemplates(Database db) {
    return db.execute('''
      CREATE TABLE IF NOT EXISTS templates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        category TEXT NOT NULL,
        due_day INTEGER,
        last_paid TEXT NOT NULL DEFAULT ''
      )
    ''');
  }

  Future<int> insertExpense(Expense expense) async {
    final db = await database;

    return db.insert(
      'expenses',
      expense.toMap(),
    );
  }

  Future<List<Expense>> getExpenses() async {
    final db = await database;

    final rows = await db.query(
      'expenses',
      orderBy: 'date DESC, id DESC',
    );

    return rows.map(Expense.fromMap).toList();
  }

  /// Returns the number of rows changed (0 if the ID was not found).
  Future<int> updateExpense(Expense expense) async {
    final db = await database;

    return db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  /// Returns the number of rows deleted.
  Future<int> deleteExpense(int id) async {
    final db = await database;

    return db.delete(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

// =====================================================
// DASHBOARD
// =====================================================

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() =>
      _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Expense> _expenses = [];

  // First day of the month being shown.
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  List<Expense> get _monthExpenses => _expenses
      .where((e) =>
          e.date.year == _month.year && e.date.month == _month.month)
      .toList();

  void _showMonth(DateTime date) {
    setState(() {
      _month = DateTime(date.year, date.month);
    });
  }

  String get _monthLabel {
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${names[_month.month - 1]} ${_month.year}';
  }

  // One budget applies to every month. It is kept in a small text file,
  // so the expense database does not change.
  double? _budget;

  Future<File> get _budgetFile async =>
      File(p.join(await getDatabasesPath(), 'monthly_budget.txt'));

  Future<void> _loadBudget() async {
    try {
      final file = await _budgetFile;
      if (!await file.exists()) return;
      final value = double.tryParse(await file.readAsString());
      if (mounted) setState(() => _budget = value);
    } catch (error) {
      debugPrint('Budget loading error: $error');
    }
  }

  Future<void> _setBudget() async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => BudgetDialog(current: _budget),
    );

    if (text == null || !mounted) return;

    await _saveBudget(text);
  }

  Future<void> _saveBudget(String text) async {
    try {
      final file = await _budgetFile;
      // An empty value removes the budget.
      await file.writeAsString(text);
      if (mounted) setState(() => _budget = double.tryParse(text));
    } catch (error) {
      debugPrint('Budget saving error: $error');
      if (mounted) _showMessage('Failed to save budget.');
    }
  }

  Future<void> _runTool(String action) async {
    try {
      final message = action == 'reminder'
          ? await chooseReminder(context)
          : await checkWallet(context, _expenses);
      if (action == 'wallet') await _loadExpenses();
      if (message != null && mounted) _showMessage(message);
    } catch (error) {
      debugPrint('$action error: $error');
      if (mounted) _showMessage('That did not work.');
    }
  }

  Future<void> _onMenu(String action) async {
    if (action == 'budget') return _setBudget();
    if (action == 'reminder' || action == 'wallet') return _runTool(action);

    try {
      if (action == 'restore') {
        final result = await restoreBackup();
        if (result == null || !mounted) return;

        // Keep the current budget if one is already set.
        if (_budget == null && result.budget != null) {
          await _saveBudget(result.budget.toString());
        }
        await _loadExpenses();
        await _loadDue();
        if (mounted) _showMessage('Restored ${result.added} expense(s).');
        return;
      }

      final saved = action == 'backup'
          ? await saveBackup(_expenses, _budget)
          : await exportCsv(_expenses);

      if (saved && mounted) _showMessage('File saved.');
    } catch (error) {
      debugPrint('Backup error: $error');
      if (mounted) _showMessage('That did not work. Check the file.');
    }
  }

  void _showCategories() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(title: Text('By Category, $_monthLabel')),
            if (_categoryTotals.isEmpty)
              const ListTile(title: Text('No expenses this month.')),
            ..._categoryTotals.map(
              (entry) => ListTile(
                leading: Icon(_categoryIcon(entry.key), color: Colors.teal),
                title: Text(entry.key),
                subtitle: LinearProgressIndicator(
                  value: entry.value / _totalExpenses,
                ),
                trailing: Text(_formatPeso(entry.value)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _search() async {
    final expense = await showSearch<Expense?>(
      context: context,
      delegate: ExpenseSearch(_expenses, _formatPeso, _formatDate),
    );

    if (expense != null && mounted) await _editExpense(expense);
  }

  // Totals per category for the selected month, largest first.
  List<MapEntry<String, double>> get _categoryTotals {
    final totals = <String, double>{};
    for (final e in _monthExpenses) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    return totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
  }

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadExpenses();
    _loadBudget();
    _loadDue();
    _loadMonthCount();
    restoreReminder();
  }

  int _monthCount = 6;

  Future<File> get _monthCountFile async =>
      File(p.join(await getDatabasesPath(), 'history_months.txt'));

  Future<void> _loadMonthCount() async {
    try {
      final file = await _monthCountFile;
      if (!await file.exists()) return;
      final value = int.tryParse(await file.readAsString());
      if (mounted && const [3, 6, 12, 24].contains(value)) {
        setState(() => _monthCount = value!);
      }
    } catch (error) {
      debugPrint('Setting loading error: $error');
    }
  }

  Future<void> _setMonthCount(int value) async {
    setState(() => _monthCount = value);
    try {
      await (await _monthCountFile).writeAsString('$value');
    } catch (error) {
      debugPrint('Setting saving error: $error');
    }
  }

  List<Template> _due = [];

  Future<void> _loadDue() async {
    try {
      final now = DateTime.now();
      final due = (await getTemplates()).where((t) => t.isDue(now)).toList();
      if (mounted) setState(() => _due = due);
    } catch (error) {
      debugPrint('Bill loading error: $error');
    }
  }

  Future<void> _useTemplate(Template t) async {
    final saved = await _addExpense(
      Expense(
        title: t.title,
        amount: t.amount,
        category: t.category,
        date: DateTime.now(),
      ),
    );

    if (saved && t.dueDay != null) await _skipBill(t);
  }

  Future<void> _skipBill(Template t) async {
    try {
      await markPaid(t);
      await _loadDue();
    } catch (error) {
      debugPrint('Bill update error: $error');
      if (mounted) _showMessage('Failed to update the bill.');
    }
  }

  Future<void> _quickAdd() async {
    final picked = await Navigator.push<Template>(
      context,
      MaterialPageRoute(builder: (_) => const QuickAddScreen()),
    );

    if (!mounted) return;
    await _loadDue();
    if (picked != null && mounted) await _useTemplate(picked);
  }

  Future<void> _loadExpenses() async {
    try {
      final expenses =
          await ExpenseDatabase.instance.getExpenses();

      if (!mounted) return;

      setState(() {
        _expenses = expenses;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load expenses.';
      });

      debugPrint('Database loading error: $error');
    }
  }

  double get _totalExpenses {
    return _monthExpenses.fold<double>(
      0,
      (sum, expense) => sum + expense.amount,
    );
  }

  String _formatPeso(double amount) {
    final parts = amount.toStringAsFixed(2).split('.');

    final wholeNumber = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );

    return '₱$wholeNumber.${parts[1]}';
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Food':
        return Icons.restaurant;
      case 'Transportation':
        return Icons.directions_bus;
      case 'Shopping':
        return Icons.shopping_bag;
      case 'Bills':
        return Icons.receipt_long;
      case 'Entertainment':
        return Icons.movie;
      default:
        return Icons.category;
    }
  }

  Future<FormResult?> _openForm([Expense? expense]) {
    return Navigator.push<FormResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseFormScreen(expense: expense),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<bool> _addExpense([Expense? prefill]) async {
    final result = await _openForm(prefill);

    if (result == null || !mounted) return false;

    try {
      await ExpenseDatabase.instance.insertExpense(result.expense);
      await _loadExpenses();

      if (!mounted) return true;
      _showMonth(result.expense.date);
      _showMessage('Expense saved successfully!');
      return true;
    } catch (error) {
      debugPrint('Database saving error: $error');

      if (!mounted) return false;
      _showMessage('Failed to save expense.');
      return false;
    }
  }

  Future<void> _editExpense(Expense original) async {
    final result = await _openForm(original);

    if (result == null || !mounted) return;

    final action = result.delete ? 'delete' : 'update';

    try {
      final count = result.delete
          ? await ExpenseDatabase.instance.deleteExpense(original.id!)
          : await ExpenseDatabase.instance.updateExpense(result.expense);

      await _loadExpenses();

      if (!mounted) return;
      if (!result.delete) _showMonth(result.expense.date);
      _showMessage(
        count == 1 ? 'Expense ${action}d successfully!' : 'Expense not found.',
      );
    } catch (error) {
      debugPrint('Database $action error: $error');

      if (!mounted) return;
      _showMessage('Failed to $action expense.');
    }
  }

  int _tab = 0; // 0 Home, 1 Expenses, 2 Goals

  Widget _dueCard() {
    return Card(
                          child: Column(
                            children: _due.map((bill) {
                              return ListTile(
                                title: Text('${bill.title} is due'),
                                subtitle: Text(_formatPeso(bill.amount)),
                                onTap: () => _useTemplate(bill),
                                leading: const Icon(
                                  Icons.event_repeat,
                                  color: Colors.teal,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextButton(
                                      onPressed: () => _skipBill(bill),
                                      child: const Text('Skip'),
                                    ),
                                    FilledButton(
                                      onPressed: () => _useTemplate(bill),
                                      child: const Text('Pay'),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(const ['Home', 'Expenses', 'Goals'][_tab]),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: _isLoading ? null : _search,
          ),
          PopupMenuButton<String>(
            enabled: !_isLoading && _errorMessage == null,
            onSelected: _onMenu,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'budget', child: Text('Budget')),
              PopupMenuItem(value: 'wallet', child: Text('Wallet check')),
              PopupMenuItem(value: 'reminder', child: Text('Daily reminder')),
              PopupMenuItem(value: 'backup', child: Text('Back up')),
              PopupMenuItem(value: 'restore', child: Text('Restore')),
              PopupMenuItem(value: 'csv', child: Text('Export CSV')),
            ],
          ),
        ],
      ),

      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_errorMessage!),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () {
                          setState(() {
                            _isLoading = true;
                          });
                          _loadExpenses();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _tab == 2
                  ? GoalsView(expenses: _expenses, formatPeso: _formatPeso)
              : _tab == 0
                  ? HomeView(
                      expenses: _expenses,
                      budget: _budget,
                      formatPeso: _formatPeso,
                      formatDate: _formatDate,
                      onOpen: _editExpense,
                      onQuickAdd: _quickAdd,
                      onSeeAll: () {
                        _showMonth(DateTime.now());
                        setState(() => _tab = 1);
                      },
                      dueBills: _due.isEmpty ? null : _dueCard(),
                      monthCount: _monthCount,
                      onMonthCount: _setMonthCount,
                    )
                  : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Monthly Overview',
                        style: TextStyle(fontSize: 20),
                      ),

                      const SizedBox(height: 8),

                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Previous month',
                            icon: const Icon(Icons.chevron_left),
                            onPressed: () => _showMonth(
                              DateTime(_month.year, _month.month - 1),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              _monthLabel,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next month',
                            icon: const Icon(Icons.chevron_right),
                            onPressed: () => _showMonth(
                              DateTime(_month.year, _month.month + 1),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text('Total Expenses'),

                              const SizedBox(height: 10),

                              Text(
                                _formatPeso(_totalExpenses),
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.teal,
                                ),
                              ),

                              if (_budget case final budget?) ...[
                                const SizedBox(height: 12),
                                LinearProgressIndicator(
                                  value: (_totalExpenses / budget)
                                      .clamp(0.0, 1.0),
                                  color: _totalExpenses > budget
                                      ? Theme.of(context).colorScheme.error
                                      : Colors.teal,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _totalExpenses > budget
                                      ? '${_formatPeso(_totalExpenses - budget)} over your ${_formatPeso(budget)} budget'
                                      : '${_formatPeso(budget - _totalExpenses)} left of ${_formatPeso(budget)}',
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: _quickAdd,
                            icon: const Icon(Icons.bolt),
                            label: const Text('Quick Add'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: _showCategories,
                            icon: const Icon(Icons.pie_chart),
                            label: const Text('Categories'),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      const Text(
                        'Expenses',
                        style: TextStyle(fontSize: 20),
                      ),

                      const SizedBox(height: 12),

                      if (_monthExpenses.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 30,
                          ),
                          child: Center(
                            child: Text(
                              'No expenses this month. Tap + to add one.',
                            ),
                          ),
                        )
                      else
                        Card(
                          child: Column(
                            children: _monthExpenses.map((expense) {
                              return ListTile(
                                onTap: () => _editExpense(expense),
                                leading: CircleAvatar(
                                  backgroundColor:
                                      Colors.teal.shade100,
                                  child: Icon(
                                    _categoryIcon(
                                      expense.category,
                                    ),
                                    color: Colors.teal.shade800,
                                  ),
                                ),

                                title: Text(expense.title),

                                subtitle: Text(
                                  '${expense.category} • '
                                  '${_formatDate(expense.date)}',
                                ),

                                trailing: Text(
                                  _formatPeso(expense.amount),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.list), label: 'Expenses'),
          NavigationDestination(icon: Icon(Icons.flag), label: 'Goals'),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: _addExpense,
        tooltip: 'Add Expense',
        child: const Icon(Icons.add),
      ),
    );
  }
}

// =====================================================
// ADD / EDIT EXPENSE SCREEN
// =====================================================

class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({super.key, this.expense});

  /// Null when adding, set when editing.
  final Expense? expense;

  @override
  State<ExpenseFormScreen> createState() =>
      _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _amountController = TextEditingController();

  final List<String> _categories = [...expenseCategories];

  String _selectedCategory = 'Food';
  DateTime _selectedDate = DateTime.now();

  bool get _isEditing => widget.expense?.id != null;

  @override
  void initState() {
    super.initState();

    final expense = widget.expense;
    if (expense == null) return;

    _titleController.text = expense.title;
    _amountController.text = expense.amount.toStringAsFixed(2);
    _selectedCategory = expense.category;
    _selectedDate = expense.date;

    // The dropdown crashes if its value is not in the list.
    if (!_categories.contains(expense.category)) {
      _categories.add(expense.category);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selectedDate != null && mounted) {
      setState(() {
        // Keep the original time so same-day ordering stays stable.
        _selectedDate = selectedDate.copyWith(
          hour: _selectedDate.hour,
          minute: _selectedDate.minute,
          second: _selectedDate.second,
        );
      });
    }
  }

  void _saveExpense() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final expense = Expense(
      id: widget.expense?.id,
      title: _titleController.text.trim(),
      amount: double.parse(_amountController.text.trim()),
      category: _selectedCategory,
      date: _selectedDate,
    );

    Navigator.pop<FormResult>(
      context,
      (expense: expense, delete: false),
    );
  }

  Future<void> _confirmDelete() async {
    final expense = widget.expense!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text('"${expense.title}" will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    Navigator.pop<FormResult>(
      context,
      (expense: expense, delete: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Expense' : 'Add Expense'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),

      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Expense Title',
                prefixIcon: Icon(Icons.edit),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter an expense title';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: '₱ ',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final amount = double.tryParse(
                  value?.trim() ?? '',
                );

                if (amount == null ||
                    !amount.isFinite ||
                    amount <= 0) {
                  return 'Enter an amount greater than zero';
                }

                return null;
              },
            ),

            const SizedBox(height: 20),

            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: _categories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedCategory = value;
                  });
                }
              },
            ),

            const SizedBox(height: 20),

            ListTile(
              title: const Text('Expense Date'),
              subtitle: Text(
                '${_selectedDate.day}/'
                '${_selectedDate.month}/'
                '${_selectedDate.year}',
              ),
              trailing: const Icon(Icons.calendar_today),
              onTap: _selectDate,
            ),

            const SizedBox(height: 30),

            FilledButton.icon(
              onPressed: _saveExpense,
              icon: const Icon(Icons.save),
              label: Text(_isEditing ? 'Save Changes' : 'Save Expense'),
            ),

            const SizedBox(height: 12),

            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),

            if (_isEditing) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _confirmDelete,
                icon: const Icon(Icons.delete),
                label: const Text('Delete'),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
// =====================================================
// BUDGET DIALOG
// =====================================================

class BudgetDialog extends StatefulWidget {
  const BudgetDialog({super.key, this.current});

  final double? current;

  @override
  State<BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<BudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(
    text: widget.current?.toStringAsFixed(2) ?? '',
  );

  String get _value => _controller.text.replaceAll(',', '').trim();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Monthly Budget'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            prefixText: '₱ ',
            helperText: 'Leave empty to remove the budget',
          ),
          validator: (_) {
            if (_value.isEmpty) return null;
            final amount = double.tryParse(_value);
            if (amount == null || !amount.isFinite || amount <= 0) {
              return 'Enter an amount greater than zero';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _value);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

// =====================================================
// SEARCH
// =====================================================

class ExpenseSearch extends SearchDelegate<Expense?> {
  ExpenseSearch(this.expenses, this.formatPeso, this.formatDate)
      : super(searchFieldLabel: 'Search by title');

  final List<Expense> expenses;
  final String Function(double) formatPeso;
  final String Function(DateTime) formatDate;

  @override
  List<Widget> buildActions(BuildContext context) => [
        IconButton(
          tooltip: 'Clear',
          icon: const Icon(Icons.clear),
          onPressed: () => query = '',
        ),
      ];

  @override
  Widget buildLeading(BuildContext context) =>
      BackButton(onPressed: () => close(context, null));

  @override
  Widget buildSuggestions(BuildContext context) => buildResults(context);

  @override
  Widget buildResults(BuildContext context) {
    final text = query.trim().toLowerCase();

    if (text.isEmpty) {
      return const Center(child: Text('Type a title to search.'));
    }

    final matches = expenses
        .where((e) => e.title.toLowerCase().contains(text))
        .toList();

    if (matches.isEmpty) {
      return const Center(child: Text('No matching expenses.'));
    }

    return ListView(
      children: matches.map((e) {
        return ListTile(
          title: Text(e.title),
          subtitle: Text('${e.category} • ${formatDate(e.date)}'),
          trailing: Text(formatPeso(e.amount)),
          onTap: () => close(context, e),
        );
      }).toList(),
    );
  }
}
