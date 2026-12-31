import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'backup.dart';
import 'budget_dialog.dart';
import 'budget_history.dart';
import 'database.dart';
import 'expense.dart';
import 'expense_days.dart';
import 'expense_form.dart';
import 'expense_search.dart';
import 'goals.dart';
import 'goals_data.dart';
import 'guide_data.dart';
import 'help.dart';
import 'home.dart';
import 'home_widget.dart';
import 'look_screen.dart';
import 'mascot.dart';
import 'money_moments.dart';
import 'motion.dart';
import 'quick_add.dart';
import 'recap.dart';
import 'recap_data.dart';
import 'reminder.dart';
import 'safe_file.dart';
import 'theme.dart';
import 'tour.dart';
import 'walkthrough.dart';
import 'wallet.dart';
import 'widgets.dart';

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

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

  String get _monthLabel => '${_monthNames[_month.month - 1]} ${_month.year}';

  // One budget applies to every month. It is kept in a small text file,
  // so the expense database does not change.
  double? _budget;

  // The budgets of past months, for the graph on Home.
  BudgetHistory _budgets = {};

  Future<File> get _budgetFile async =>
      File(p.join(await getDatabasesPath(), 'monthly_budget.txt'));

  Future<void> _loadBudget() async {
    try {
      final file = await _budgetFile;
      final value = await file.exists()
          ? double.tryParse(await file.readAsString())
          : null;
      if (!mounted) return;
      setState(() => _budget = value);
      await _syncBudgets();
    } catch (error) {
      debugPrint('Budget loading error: $error');
    }
  }

  /// Loads the budget history and adds the budget of this month if it
  /// changed. This also saves the first one after updating to version 3.6.
  Future<void> _syncBudgets() async {
    try {
      final history = await loadBudgetHistory();
      final now = DateTime.now();
      if (plannedBudget(history, now) != _budget) {
        history[budgetKey(now)] = _budget;
        await saveBudgetHistory(history);
      }
      if (mounted) setState(() => _budgets = history);
    } catch (error) {
      debugPrint('Budget history error: $error');
    }
  }

  Future<void> _setBudget() async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => BudgetDialog(current: _budget),
    );

    if (text == null || !mounted) return;

    await _saveBudget(text);
    await _answerBudget();
  }

  // The last month when the user answered the budget question on Home.
  // Null until it is loaded.
  String? _answeredMonth;

  bool get _askBudget =>
      _answeredMonth != null &&
      _answeredMonth != Template.monthKey(DateTime.now());

  Future<File> get _answeredFile async =>
      File(p.join(await getDatabasesPath(), 'budget_asked.txt'));

  Future<void> _loadAnswered() async {
    try {
      final file = await _answeredFile;
      final month = await file.exists() ? await file.readAsString() : '';
      if (mounted) setState(() => _answeredMonth = month);
    } catch (error) {
      debugPrint('Budget question loading error: $error');
    }
  }

  /// Hides the budget question until next month.
  Future<void> _answerBudget() async {
    final month = Template.monthKey(DateTime.now());
    if (mounted) setState(() => _answeredMonth = month);
    try {
      await writeSafely(await _answeredFile, month);
    } catch (error) {
      debugPrint('Budget question saving error: $error');
    }
  }

  // The last month whose recap card was opened or dismissed. Null until
  // it is loaded.
  String? _recapSeen;

  DateTime get _lastMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month - 1);
  }

  bool get _showRecapCard =>
      _recapSeen != null &&
      _recapSeen != budgetKey(_lastMonth) &&
      recapMonths(_expenses, DateTime.now()).contains(_lastMonth);

  Future<void> _loadSeen() async {
    var seen = '';
    try {
      seen = await loadRecapSeen();
    } catch (error) {
      debugPrint('Recap loading error: $error');
    }
    if (mounted) setState(() => _recapSeen = seen);
  }

  /// Hides the recap card until the next month ends.
  Future<void> _dismissRecap() async {
    final month = budgetKey(_lastMonth);
    setState(() => _recapSeen = month);
    try {
      await saveRecapSeen(month);
    } catch (error) {
      debugPrint('Recap saving error: $error');
    }
  }

  Future<void> _openRecap(DateTime month) async {
    if (month == _lastMonth) _dismissRecap();
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => RecapScreen(
          month: month,
          expenses: _expenses,
          budgets: _budgets,
          noSpend: _noSpend,
          formatPeso: _formatPeso,
        ),
      ),
    );
  }

  Future<void> _openRecaps() async {
    // The Goals tab may have changed the no-spend days.
    await _loadNoSpend();
    if (!mounted) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => RecapListScreen(
          expenses: _expenses,
          budgets: _budgets,
          noSpend: _noSpend,
          formatPeso: _formatPeso,
          onOpen: _openRecap,
        ),
      ),
    );
  }

  Future<void> _openLook() => Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const LookScreen()),
      );

  Future<void> _openHelp() async {
    // Help returns true for "Show me around".
    final tour = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const HelpScreen()),
    );
    if (tour == true) await _startTour();
  }

  bool _touring = false;

  /// Asks which tab, then points at its real buttons.
  Future<void> _startTour() async {
    if (_touring || !mounted || _isLoading || _errorMessage != null) return;
    _touring = true;
    final tab = await pickTour(context);
    if (tab != null && mounted) {
      setState(() => _tab = tab.index); // same order as the tabs
      if (_tab != 2) _loadNoSpend();
      // Lets the tab fade in, and Goals load, before anything is measured.
      for (var i = 0; i < 10 && mounted; i++) {
        await Future<void>.delayed(screenChange);
        if (TourTarget.find(tab.steps.first.spot) != null) break;
      }
      if (mounted) await showTour(context, tab);
    }
    _touring = false;
  }

  // Null until it is loaded. False shows the guide card on Home.
  bool? _guideSeen;

  Future<void> _loadGuide() async {
    final seen = await guideSeen();
    if (mounted) setState(() => _guideSeen = seen);
  }

  /// Hides the guide card for good.
  Future<void> _dismissGuide() async {
    setState(() => _guideSeen = true);
    await markGuideSeen();
  }

  Future<void> _showGuide() async {
    await _dismissGuide();
    await _startTour();
  }

  Widget _budgetPrompt() {
    final now = DateTime.now();
    final last = DateTime(now.year, now.month - 1);
    return BudgetPrompt(
      month: _monthNames[now.month - 1],
      lastMonth: _monthNames[last.month - 1],
      lastSpent: _expenses
          .where((e) =>
              e.date.year == last.year && e.date.month == last.month)
          .fold(0, (sum, e) => sum + e.amount),
      budget: _budget,
      formatPeso: _formatPeso,
      onSet: _setBudget,
      onDone: _answerBudget,
    );
  }

  Future<void> _saveBudget(String text) async {
    try {
      final file = await _budgetFile;
      // An empty value removes the budget.
      await writeSafely(file, text);
      if (!mounted) return;
      setState(() => _budget = double.tryParse(text));
      refreshHomeWidget();
      await _syncBudgets();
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
    if (action == 'help') return _openHelp();
    if (action == 'reminder' || action == 'wallet') return _runTool(action);

    try {
      if (action == 'restore') {
        final result = await restoreBackup();
        if (result == null || !mounted) return;
        setState(() => _goalsVersion++);
        await _loadNoSpend();

        // Keep the current budget if one is already set.
        if (_budget == null && result.budget != null) {
          await _saveBudget(result.budget.toString());
        } else {
          await _syncBudgets();
        }
        await _loadExpenses();
        await _loadDue();
        if (mounted) _showMessage('Restored ${result.added} expense(s).');
        return;
      }

      final saved = action == 'backup'
          ? await saveBackup(_expenses, _budget, _budgets)
          : await exportCsv(_expenses);

      if (saved && mounted) {
        _showMessage(
          action == 'backup'
              ? 'Backup saved: ${_expenses.length} expense(s).'
              : 'File saved.',
        );
      }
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
                leading: CategoryIcon(entry.key),
                title: Text(entry.key),
                subtitle: FillBar(entry.value / _totalExpenses),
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
    // The question needs to know the budget first.
    _loadBudget().then((_) => _loadAnswered());
    _loadDue();
    _loadMonthCount();
    _loadNoSpend();
    _loadSeen();
    _loadGuide();
    restoreReminder();
    listenToHomeWidget(() {
      // A form that is already open may hold unsaved text.
      if (mounted && !_formOpen) _addExpense();
    });
    // The app can stay open in the background until a new month starts.
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  late final AppLifecycleListener _lifecycle;

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  // Days marked "No spend today" on the Goals tab. Home needs them for
  // the streak.
  Set<String> _noSpend = {};

  Future<void> _loadNoSpend() async {
    try {
      final goals = await loadGoals();
      if (mounted) setState(() => _noSpend = goals?.noSpend ?? {});
    } catch (error) {
      debugPrint('Goals loading error: $error');
    }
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
      await writeSafely(await _monthCountFile, '$value');
    } catch (error) {
      debugPrint('Setting saving error: $error');
    }
  }

  List<Template> _due = [];

  // Favorites first, then bills by due day.
  List<Template> _templates = [];

  Future<void> _loadDue() async {
    try {
      final now = DateTime.now();
      final all = await getTemplates();
      if (!mounted) return;
      setState(() {
        _due = all.where((t) => t.isDue(now)).toList();
        _templates = all;
      });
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
      refreshHomeWidget();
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

  bool _formOpen = false;

  Future<FormResult?> _openForm([Expense? expense]) async {
    _formOpen = true;
    final result = await Navigator.push<FormResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseFormScreen(expense: expense),
      ),
    );
    _formOpen = false;
    return result;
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: context.colors.header,
          content: ExpenseSaved(_formatPeso(result.expense.amount)),
        ),
      );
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
            leading: CategoryIcon(bill.category),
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

  Widget _monthPicker(AppColors colors) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Previous month',
          color: colors.onHeader,
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _showMonth(DateTime(_month.year, _month.month - 1)),
        ),
        Expanded(
          child: Text(
            _monthLabel,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: colors.onHeader,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Next month',
          color: colors.onHeader,
          icon: const Icon(Icons.chevron_right),
          onPressed: () => _showMonth(DateTime(_month.year, _month.month + 1)),
        ),
      ],
    );
  }

  Widget _expensesView(AppColors colors) {
    final total = _totalExpenses;
    final budget = _budget;
    final detail = budget == null
        ? 'Tap here to set a budget.'
        : total > budget
            ? '${_formatPeso(total - budget)} over your '
                '${_formatPeso(budget)} budget'
            : '${_formatPeso(budget - total)} left of ${_formatPeso(budget)}';
    final days = groupByDay(
      _monthExpenses,
      _noSpend.where((day) => day.startsWith(budgetKey(_month))),
    );

    return ScrollPage(
      children: [
        HeaderArea(
          child: Column(
            children: [
              TourTarget(
                TourSpot.month,
                child: _monthPicker(colors),
              ),
              TourTarget(
                TourSpot.total,
                child: SpendingCard(
                  label: 'Total expenses',
                  total: total,
                  budget: budget,
                  detail: detail,
                  formatPeso: _formatPeso,
                  onTap: _setBudget,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  TourTarget(
                    TourSpot.quickButton,
                    child: FilledButton.tonalIcon(
                      onPressed: _quickAdd,
                      icon: const Icon(Icons.bolt),
                      label: const Text('Quick Add'),
                    ),
                  ),
                  TourTarget(
                    TourSpot.categories,
                    child: FilledButton.tonalIcon(
                      onPressed: _showCategories,
                      icon: const Icon(Icons.pie_chart),
                      label: const Text('Categories'),
                    ),
                  ),
                ],
              ),
              if (days.isEmpty)
                const TourTarget(
                  TourSpot.days,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Column(
                        children: [
                          Mascot(Mood.sleepy, size: 120),
                          SizedBox(height: 8),
                          Text('No expenses this month. Tap + to add one.'),
                        ],
                      ),
                    ),
                  ),
                )
              else
                ExpenseDays(
                  days: days,
                  formatPeso: _formatPeso,
                  onTap: _editExpense,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _body(AppColors colors) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_errorMessage!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                setState(() => _isLoading = true);
                _loadExpenses();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_tab == 1) return _expensesView(colors);

    if (_tab == 2) {
      return GoalsView(
        key: ValueKey(_goalsVersion),
        expenses: _expenses,
        formatPeso: _formatPeso,
      );
    }

    return HomeView(
      expenses: _expenses,
      budget: _budget,
      budgets: _budgets,
      formatPeso: _formatPeso,
      onQuickAdd: _quickAdd,
      templates: _templates,
      onTemplate: _useTemplate,
      noSpend: _noSpend,
      dueBills: _due.isEmpty ? null : _dueCard(),
      // One card at a time: the guide, then the recap, then the budget.
      guideCard: _guideSeen == false
          ? GuideCard(onShow: _showGuide, onDismiss: _dismissGuide)
          : null,
      recapCard: _guideSeen == true && _showRecapCard
          ? RecapCard(
              month: _lastMonth,
              onOpen: () => _openRecap(_lastMonth),
              onDismiss: _dismissRecap,
            )
          : null,
      budgetPrompt: _guideSeen == true &&
              _recapSeen != null &&
              !_showRecapCard &&
              _askBudget
          ? _budgetPrompt()
          : null,
      onBudget: _setBudget,
      onMascot: _openLook,
      monthCount: _monthCount,
      onMonthCount: _setMonthCount,
    );
  }

  /// The app bar. Its color fades when the season changes.
  PreferredSizeWidget _appBar(AppColors colors) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight),
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: colors.header),
        duration: reducedMotion(context) ? Duration.zero : screenChange,
        builder: (context, color, _) => AppBar(
          // Shrinks on narrow phones, where the icons need the room.
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(const ['Home', 'Expenses', 'Goals'][_tab]),
          ),
          titleTextStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: colors.onHeader,
                fontWeight: FontWeight.w800,
              ),
          backgroundColor: color,
          foregroundColor: colors.onHeader,
          scrolledUnderElevation: 0,
          actions: [
            TourTarget(
              TourSpot.budget,
              child: IconButton(
                tooltip: 'Set monthly budget',
                icon: const Icon(Icons.savings),
                onPressed:
                    _isLoading || _errorMessage != null ? null : _setBudget,
              ),
            ),
            TourTarget(
              TourSpot.recaps,
              child: IconButton(
                tooltip: 'See monthly recaps',
                icon: const Icon(Icons.insights),
                onPressed:
                    _isLoading || _errorMessage != null ? null : _openRecaps,
              ),
            ),
            TourTarget(
              TourSpot.look,
              child: IconButton(
                tooltip: 'Change season and friend',
                icon: const Icon(Icons.palette),
                onPressed: _openLook,
              ),
            ),
            // Search belongs to Expenses. The other tabs show Help here.
            if (_tab == 1)
              TourTarget(
                TourSpot.search,
                child: IconButton(
                  tooltip: 'Search expenses',
                  icon: const Icon(Icons.search),
                  onPressed: _isLoading ? null : _search,
                ),
              )
            else
              TourTarget(
                TourSpot.help,
                child: IconButton(
                  tooltip: 'Help',
                  icon: const Icon(Icons.help),
                  onPressed: _openHelp,
                ),
              ),
            TourTarget(
              TourSpot.more,
              child: PopupMenuButton<String>(
                tooltip: 'Wallet check, reminder, backup and more',
                enabled: !_isLoading && _errorMessage == null,
                onSelected: _onMenu,
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'wallet',
                    child: Text('Wallet check'),
                  ),
                  const PopupMenuItem(
                    value: 'reminder',
                    child: Text('Daily reminder'),
                  ),
                  const PopupMenuItem(value: 'backup', child: Text('Back up')),
                  const PopupMenuItem(value: 'restore', child: Text('Restore')),
                  const PopupMenuItem(value: 'csv', child: Text('Export CSV')),
                  if (_tab == 1)
                    const PopupMenuItem(value: 'help', child: Text('Help')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: _appBar(colors),
      body: ScreenFade(
        // Material, so the tap ripple of list items stays visible.
        child: Material(
          key: ValueKey(
            _isLoading ? 'loading' : _errorMessage != null ? 'error' : _tab,
          ),
          color: colors.background,
          child: _body(colors),
        ),
      ),

      bottomNavigationBar: TourTarget(
        TourSpot.tabs,
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) {
            setState(() => _tab = i);
            // Home and Expenses show the no-spend days set on Goals.
            if (i != 2) _loadNoSpend();
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.list), label: 'Expenses'),
            NavigationDestination(icon: Icon(Icons.flag), label: 'Goals'),
          ],
        ),
      ),

      floatingActionButton: TourTarget(
        TourSpot.add,
        child: FloatingActionButton(
          onPressed: _addExpense,
          tooltip: 'Add Expense',
          backgroundColor: colors.accent,
          foregroundColor: colors.onAccent,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
