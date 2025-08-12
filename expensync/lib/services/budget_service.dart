import 'package:flutter/material.dart';
import '../models/expense.dart';
import '../models/budget.dart';

class BudgetService with ChangeNotifier {
  List<Expense> _expenses = [];
  Budget _budget = Budget(
    limit: 1000.0,
    fixedExpenses: 300.0,
    savingsGoal: 200.0,
  );

  String? _currentUserId;
  String? _currentUserName;

  List<Expense> get expenses => _expenses;
  Budget get budget => _budget;

  String? get currentUserId => _currentUserId;
  String? get currentUserName => _currentUserName;

  void setInitialBudget(
      double totalBudget, double fixedExpenses, double savingsGoal) {
    _budget = Budget(
      limit: totalBudget,
      fixedExpenses: fixedExpenses,
      savingsGoal: savingsGoal,
      currentSavings: 0.0,
    );
    notifyListeners();
  }

  // Get available budget for spending (after fixed expenses)
  double getAvailableSpendingBudget() {
    return _budget.limit - _budget.fixedExpenses;
  }

  // Check if adding an expense would exceed the available budget
  bool wouldExceedBudget(double amount) {
    double totalCurrentSpending = getTotalSpending();
    double availableBudget = getAvailableSpendingBudget();
    return (totalCurrentSpending + amount) > availableBudget;
  }

  // Add expense with budget check
  bool addExpense(Expense expense) {
    if (wouldExceedBudget(expense.amount)) {
      return false; // Cannot add expense as it would exceed budget
    }

    _expenses.add(expense);
    _updateSavings();
    notifyListeners();
    return true;
  }

  void setSavingsGoal(double goal) {
    _budget = Budget(
      limit: _budget.limit,
      fixedExpenses: _budget.fixedExpenses,
      savingsGoal: goal,
      currentSavings: _budget.currentSavings,
    );
    notifyListeners();
  }

  void _updateSavings() {
    double totalSpending = getTotalSpending();
    double availableForSavings =
        _budget.limit - totalSpending - _budget.fixedExpenses;

    if (availableForSavings > 0) {
      _budget = Budget(
        limit: _budget.limit,
        fixedExpenses: _budget.fixedExpenses,
        savingsGoal: _budget.savingsGoal,
        currentSavings: availableForSavings,
      );
    }
  }

  double getTotalSpending() {
    return _expenses.fold(0.0, (sum, item) => sum + item.amount);
  }

  double getRemainingBudget() {
    return getAvailableSpendingBudget() - getTotalSpending();
  }

  double getRemainingSavingsGoal() {
    return _budget.remainingSavingsGoal;
  }

  bool isNearSavingsGoal() {
    return _budget.isNearSavingsGoal;
  }

  // Check if spending is close to the limit
  bool isNearSpendingLimit() {
    double totalSpending = getTotalSpending();
    double availableBudget = getAvailableSpendingBudget();
    return totalSpending >= (availableBudget * 0.8); // Alert at 80% of budget
  }

  double getSpendingLimit() {
    return getAvailableSpendingBudget();
  }

  double getSpendingProgress() {
    double totalSpending = getTotalSpending();
    double availableBudget = getAvailableSpendingBudget();
    return availableBudget > 0 ? totalSpending / availableBudget : 0.0;
  }

  // Check if spending is threatening savings
  bool isSpendingThreateningSavings() {
    double totalSpending = getTotalSpending();
    double availableForSavings =
        _budget.limit - totalSpending - _budget.fixedExpenses;
    return availableForSavings <= _budget.savingsGoal;
  }
}
