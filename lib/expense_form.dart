import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'expense.dart';
import 'mascot.dart';
import 'repeat.dart';
import 'repeat_sheet.dart';
import 'season_scene.dart';
import 'theme.dart';
import 'widgets.dart';

/// What the form screen sends back to the dashboard.
/// [repeat] is only set for a new expense that repeats.
typedef FormResult = ({Expense expense, bool delete, Repeat? repeat});

const backspaceKey = '<';

/// The amount after pressing one number pad key.
String typeAmount(String current, String key) {
  if (key == backspaceKey) {
    return current.isEmpty ? '' : current.substring(0, current.length - 1);
  }

  final dot = current.indexOf('.');

  if (key == '.') {
    if (dot >= 0) return current;
    return current.isEmpty ? '0.' : '$current.';
  }

  // At most two decimals and nine digits before them.
  if (dot >= 0) return current.length - dot > 2 ? current : '$current$key';
  if (current == '0') return key;
  return current.length >= 9 ? current : '$current$key';
}

/// Adds commas while keeping what was typed, such as 1500. as 1,500.
String showAmount(String typed) {
  if (typed.isEmpty) return '₱0';
  final parts = typed.split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return parts.length == 1 ? '₱$whole' : '₱$whole.${parts[1]}';
}

class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({super.key, this.expense});

  /// Null when adding. With an ID it is edited, without one it is a
  /// favorite or bill used to fill in the form.
  final Expense? expense;

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _titleController = TextEditingController();
  final _titleFocus = FocusNode();
  final List<String> _categories = [...expenseCategories];

  String _amount = '';
  String _category = expenseCategories.first;
  DateTime _date = DateTime.now();

  // True while a filled-in amount is highlighted, so typing replaces it.
  bool _replaceAmount = false;
  bool _showError = false;

  RepeatChoice _repeat = const RepeatChoice();

  /// The friend jumps as soon as there is an amount to save.
  Mood get _mood {
    if (_showError) return Mood.worried;
    return (double.tryParse(_amount) ?? 0) > 0 ? Mood.jump : Mood.happy;
  }

  bool get _isEditing => widget.expense?.id != null;

  /// Favorites and bills are already saved, so they are not repeated again.
  bool get _canRepeat => widget.expense == null;

  @override
  void initState() {
    super.initState();

    // The amount shows its cursor only while the title is not being typed.
    _titleFocus.addListener(() => setState(() {}));

    final expense = widget.expense;
    if (expense == null) return;

    _titleController.text = expense.title;
    _amount = expense.amount.toStringAsFixed(2).replaceFirst('.00', '');
    _replaceAmount = true;
    _category = expense.category;
    _date = expense.date;

    if (!_categories.contains(expense.category)) {
      _categories.add(expense.category);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _press(String key) {
    _titleFocus.unfocus();
    setState(() {
      _amount = typeAmount(_replaceAmount ? '' : _amount, key);
      _replaceAmount = false;
      _showError = false;
    });
  }

  /// Changes the day but keeps the time, so same-day order stays stable.
  void _setDay(DateTime day) {
    setState(() {
      _date = DateTime(
        day.year,
        day.month,
        day.day,
        _date.hour,
        _date.minute,
        _date.second,
      );
    });
  }

  Future<void> _pickDate() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (day != null && mounted) _setDay(day);
  }

  void _save() {
    final amount = double.tryParse(_amount) ?? 0;
    if (amount <= 0) {
      setState(() => _showError = true);
      return;
    }

    final title = _titleController.text.trim();
    final expense = Expense(
      id: widget.expense?.id,
      // Without a title, the category is used.
      title: title.isEmpty ? _category : title,
      amount: amount,
      category: _category,
      date: _date,
    );

    Navigator.pop<FormResult>(context, (
      expense: expense,
      delete: false,
      repeat: _canRepeat ? _repeat.from(_date) : null,
    ));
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
      (expense: expense, delete: true, repeat: null),
    );
  }

  Widget _header(AppColors colors) {
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  // Tapping the amount returns to it and removes the highlight,
                  // so single digits can be changed.
                  onTap: () {
                    _titleFocus.unfocus();
                    setState(() => _replaceAmount = false);
                  },
                  behavior: HitTestBehavior.opaque,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: _replaceAmount
                                ? colors.onHeader.withValues(alpha: 0.18)
                                : null,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            showAmount(_amount),
                            style: TextStyle(
                              fontSize: 56,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              color: colors.onHeader,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        if (!_titleFocus.hasFocus)
                          // A new key restarts the blinking after each press.
                          _Cursor(key: ValueKey(_amount), color: colors.onHeader),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Mascot(_mood, size: 92),
            ],
          ),
          if (_showError)
            Text(
              'Enter an amount first.',
              style: TextStyle(
                color: colors.onHeader,
                fontWeight: FontWeight.w800,
              ),
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            focusNode: _titleFocus,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'What was it for? (optional)',
              filled: true,
              fillColor: colors.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );

    return Stack(
      children: [
        const Positioned.fill(child: SeasonScene(sky: false, ground: 0.72)),
        content,
      ],
    );
  }

  Widget _categoryTile(String category) {
    final selected = category == _category;
    final radius = BorderRadius.circular(24);

    return Semantics(
      selected: selected,
      child: Material(
        color: categoryStyle(category).color.withValues(alpha: 0.18),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? BorderSide(
                  color: Theme.of(context).colorScheme.onSurface,
                  width: 3,
                )
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () => setState(() => _category = category),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  CategoryIcon(category, size: 40),
                  const SizedBox(height: 4),
                  Text(
                    category,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateButton(
    AppColors colors,
    String label,
    bool selected,
    VoidCallback onPressed,
  ) {
    return Expanded(
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          backgroundColor: selected ? colors.main : colors.key,
          foregroundColor: selected
              ? colors.onMain
              : Theme.of(context).colorScheme.onSurface,
        ),
        child: FittedBox(child: Text(label)),
      ),
    );
  }

  /// Shows how it repeats, and opens the choices.
  Widget _repeatRow(AppColors colors) {
    final rule = _repeat.from(_date);
    final radius = BorderRadius.circular(20);
    const bold = TextStyle(fontSize: 15, fontWeight: FontWeight.w800);

    return Semantics(
      button: true,
      child: Material(
        color: rule == null ? colors.card : colors.key,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            _titleFocus.unfocus();
            pickRepeat(
              context,
              date: _date,
              choice: _repeat,
              onChanged: (value) => setState(() => _repeat = value),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                const Icon(Icons.repeat),
                const SizedBox(width: 12),
                const Text('Ulitin?', style: bold),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    rule?.label ?? 'One time',
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: bold,
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _padKey(String key) {
    final isBackspace = key == backspaceKey;
    return PadKey(
      onTap: () => _press(key),
      // Holding backspace clears the amount.
      onLongPress: isBackspace
          ? () => setState(() {
                _amount = '';
                _replaceAmount = false;
              })
          : null,
      child: isBackspace
          ? const Icon(Icons.backspace_outlined, semanticLabel: 'Delete')
          : PadKey.label(key),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final isToday = DateUtils.isSameDay(_date, now);
    final isYesterday = DateUtils.isSameDay(_date, yesterday);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit expense' : 'How much?'),
        titleTextStyle: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: colors.onHeader,
              fontWeight: FontWeight.w800,
            ),
        backgroundColor: colors.header,
        foregroundColor: colors.onHeader,
        scrolledUnderElevation: 0,
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(colors),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: GridView.count(
                        crossAxisCount: 3,
                        childAspectRatio: 1.4,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        children: _categories.map(_categoryTile).toList(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Row(
                        spacing: 8,
                        children: [
                          _dateButton(
                            colors,
                            'Today',
                            isToday,
                            () => _setDay(now),
                          ),
                          _dateButton(
                            colors,
                            'Yesterday',
                            isYesterday,
                            () => _setDay(yesterday),
                          ),
                          _dateButton(
                            colors,
                            isToday || isYesterday
                                ? 'Pick date'
                                : '${_date.day}/${_date.month}/${_date.year}',
                            !isToday && !isYesterday,
                            _pickDate,
                          ),
                        ],
                      ),
                    ),
                    if (_canRepeat)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: _repeatRow(colors),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: GridView.count(
                        crossAxisCount: 3,
                        childAspectRatio: 2.4,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (final key in const [
                            '1', '2', '3', '4', '5', '6',
                            '7', '8', '9', '.', '0', backspaceKey,
                          ])
                            _padKey(key),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: colors.save,
                  foregroundColor: colors.onSave,
                  textStyle: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                child: Text(_isEditing ? 'Save changes' : 'Save expense'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The blinking line after the amount.
class _Cursor extends StatefulWidget {
  const _Cursor({super.key, required this.color});

  final Color color;

  @override
  State<_Cursor> createState() => _CursorState();
}

class _CursorState extends State<_Cursor> {
  late final Timer _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      setState(() => _visible = !_visible);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      height: 50,
      decoration: BoxDecoration(
        color: _visible ? widget.color : Colors.transparent,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
