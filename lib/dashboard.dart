import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'backup.dart';
import 'budget_dialog.dart';
import 'database.dart';
import 'expense.dart';
import 'expense_form.dart';
import 'expense_search.dart';
import 'goals.dart';
import 'home.dart';
import 'quick_add.dart';
import 'reminder.dart';
import 'wallet.dart';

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
        setState(() => _goalsVersion++);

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

  // Changes after a restore, so the Goals tab reloads its settings.
  int _goalsVersion = 0;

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
                  ? GoalsView(
                      key: ValueKey(_goalsVersion),
                      expenses: _expenses,
                      formatPeso: _formatPeso,
                    )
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
