import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/expense.dart';
import '../models/expense_category.dart';
import '../services/hive_service.dart';

/// Filter options for the expense list.
enum ExpenseFilter { all, thisMonth, thisWeek, today }

/// The main state management controller for expenses.
/// Uses [ChangeNotifier] so it integrates cleanly with [Provider].
class ExpenseController extends ChangeNotifier {
  final _uuid = const Uuid();

  // ── Internal state ──────────────────────────────────────────────────────────

  List<Expense> _expenses = [];
  ExpenseFilter _activeFilter = ExpenseFilter.thisMonth;
  ExpenseCategory? _selectedCategory; // null = all categories

  // ── Getters ─────────────────────────────────────────────────────────────────

  /// All expenses, newest first.
  List<Expense> get allExpenses => List.unmodifiable(_expenses);

  /// Currently active time filter.
  ExpenseFilter get activeFilter => _activeFilter;

  /// Currently selected category filter (null = all).
  ExpenseCategory? get selectedCategory => _selectedCategory;

  /// Expenses filtered by the active time filter and category.
  List<Expense> get filteredExpenses {
    final now = DateTime.now();
    return _expenses.where((e) {
      // Time filter
      final bool passesTime = switch (_activeFilter) {
        ExpenseFilter.all => true,
        ExpenseFilter.thisMonth =>
          e.date.year == now.year && e.date.month == now.month,
        ExpenseFilter.thisWeek => _isThisWeek(e.date, now),
        ExpenseFilter.today =>
          e.date.year == now.year &&
              e.date.month == now.month &&
              e.date.day == now.day,
      };

      // Category filter
      final bool passesCategory =
          _selectedCategory == null || e.category == _selectedCategory;

      return passesTime && passesCategory;
    }).toList();
  }

  /// Total amount of [filteredExpenses].
  double get filteredTotal =>
      filteredExpenses.fold(0.0, (sum, e) => sum + e.amount);

  /// Total amount of ALL expenses.
  double get grandTotal =>
      _expenses.fold(0.0, (sum, e) => sum + e.amount);

  /// Spending breakdown by category for [filteredExpenses].
  Map<ExpenseCategory, double> get categoryTotals {
    final Map<ExpenseCategory, double> totals = {};
    for (final e in filteredExpenses) {
      totals[e.category] = (totals[e.category] ?? 0.0) + e.amount;
    }
    return totals;
  }

  // ── Initialization ───────────────────────────────────────────────────────────

  /// Loads all expenses from Hive into memory.
  Future<void> loadExpenses() async {
    final box = HiveService.expensesBox;
    _expenses = box.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
  }

  // ── CRUD Operations ──────────────────────────────────────────────────────────

  /// Adds a new expense and persists it to Hive.
  Future<void> addExpense({
    required String title,
    required double amount,
    required DateTime date,
    required ExpenseCategory category,
    String? note,
  }) async {
    final expense = Expense(
      id: _uuid.v4(),
      title: title.trim(),
      amount: amount,
      date: date,
      category: category,
      note: note?.trim(),
    );

    final box = HiveService.expensesBox;
    await box.put(expense.id, expense);

    _expenses.insert(0, expense);
    _expenses.sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
  }

  /// Updates an existing expense in Hive and in memory.
  Future<void> updateExpense(Expense updated) async {
    final box = HiveService.expensesBox;
    await box.put(updated.id, updated);

    final index = _expenses.indexWhere((e) => e.id == updated.id);
    if (index != -1) {
      _expenses[index] = updated;
      _expenses.sort((a, b) => b.date.compareTo(a.date));
      notifyListeners();
    }
  }

  /// Deletes an expense by [id] from Hive and memory.
  Future<void> deleteExpense(String id) async {
    final box = HiveService.expensesBox;
    await box.delete(id);

    _expenses.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  // ── Filter Controls ──────────────────────────────────────────────────────────

  /// Sets the active time filter and notifies listeners.
  void setFilter(ExpenseFilter filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    notifyListeners();
  }

  /// Sets the category filter. Pass [null] to show all categories.
  void setCategoryFilter(ExpenseCategory? category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  bool _isThisWeek(DateTime date, DateTime now) {
    // Monday-based week
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final start = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
    final end = start.add(const Duration(days: 7));
    return date.isAfter(start.subtract(const Duration(seconds: 1))) &&
        date.isBefore(end);
  }
}
