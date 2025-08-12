class Budget {
  final double limit;
  final double fixedExpenses;
  final double savingsGoal;
  double currentSavings;

  Budget({
    required this.limit,
    required this.fixedExpenses,
    required this.savingsGoal,
    this.currentSavings = 0.0,
  });

  double get remainingBudget => limit - fixedExpenses - currentSavings;
  double get remainingSavingsGoal => savingsGoal - currentSavings;
  bool get isNearSavingsGoal => remainingSavingsGoal <= 1000;
}
