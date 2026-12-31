import 'package:material_ui/material_ui.dart';

import 'expense.dart';
import 'widgets.dart';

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
          leading: CategoryIcon(e.category),
          title: Text(e.title),
          subtitle: Text('${e.category} • ${formatDate(e.date)}'),
          trailing: Text(formatPeso(e.amount)),
          onTap: () => close(context, e),
        );
      }).toList(),
    );
  }
}
