import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker/expense.dart';

void main() {
  test('Expense survives conversion to and from a database row', () {
    final expense = Expense(
      id: 7,
      title: 'try1',
      amount: 150,
      category: 'Food',
      date: DateTime(2026, 12, 31),
    );

    // toMap leaves out the ID, so an update never changes it.
    expect(expense.toMap().containsKey('id'), isFalse);

    final copy = Expense.fromMap({'id': 7, ...expense.toMap()});

    expect(copy.id, 7);
    expect(copy.title, 'try1');
    expect(copy.amount, 150);
    expect(copy.date, expense.date);
  });
}
