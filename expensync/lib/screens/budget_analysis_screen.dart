import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/budget_service.dart';
import '../models/expense.dart';

class BudgetAnalysisScreen extends StatelessWidget {
  // Define category colors
  final Map<String, Color> categoryColors = {
    'Food': Color(0xFF4CAF50), // Green
    'Transportation': Color(0xFF2196F3), // Blue
    'Housing': Color(0xFFF44336), // Red
    'Utilities': Color(0xFFFF9800), // Orange
    'Entertainment': Color(0xFF9C27B0), // Purple
    'Healthcare': Color(0xFF00BCD4), // Cyan
    'Shopping': Color(0xFFE91E63), // Pink
    'Education': Color(0xFF3F51B5), // Indigo
    'Other': Color(0xFF607D8B), // Blue Grey
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Budget Analysis')),
      body: Consumer<BudgetService>(
        builder: (context, budgetService, child) {
          final expenses = budgetService.expenses;
          final monthlyExpenses = expenses.where((expense) {
            final now = DateTime.now();
            return expense.date.month == now.month &&
                expense.date.year == now.year;
          }).toList();

          // Calculate category-wise totals
          Map<String, double> categoryTotals = {};
          for (var expense in monthlyExpenses) {
            categoryTotals[expense.category] =
                (categoryTotals[expense.category] ?? 0) + expense.amount;
          }

          // Create pie chart data with colors
          final pieChartData = categoryTotals.entries.map((entry) {
            final color = categoryColors[entry.key] ?? Colors.grey;
            return PieChartSectionData(
              value: entry.value,
              title: '${entry.key}\n₹${entry.value.toStringAsFixed(0)}',
              radius: 100,
              titleStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              color: color,
              showTitle: true,
            );
          }).toList();

          // Check if near savings goal
          if (budgetService.isNearSavingsGoal()) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('Savings Goal Alert'),
                  content: Text(
                    'You are within ₹1000 of your savings goal! Consider controlling your expenses to meet your goal.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('OK'),
                    ),
                  ],
                ),
              );
            });
          }

          return SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly Budget Overview',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Budget: ₹${budgetService.budget.limit.toStringAsFixed(2)}',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Fixed Expenses: ₹${budgetService.budget.fixedExpenses.toStringAsFixed(2)}',
                          style: TextStyle(fontSize: 16),
                        ),
                        SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Savings Goal: ₹${budgetService.budget.savingsGoal.toStringAsFixed(2)}',
                                style: TextStyle(fontSize: 16),
                              ),
                            ),
                            TextButton(
                              onPressed: () => _showSetSavingsGoalDialog(
                                  context, budgetService),
                              child: Text('Update Goal'),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Current Savings: ₹${budgetService.budget.currentSavings.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 16,
                            color: budgetService.budget.currentSavings >=
                                    budgetService.budget.savingsGoal
                                ? Colors.green
                                : Colors.orange,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Remaining Budget: ₹${budgetService.getRemainingBudget().toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: budgetService.getRemainingBudget() >= 0
                                ? Colors.green
                                : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24),
                Text(
                  'Category-wise Spending',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                SizedBox(height: 16),
                Container(
                  height: 300,
                  child: PieChart(
                    PieChartData(
                      sections: pieChartData,
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      startDegreeOffset: -90,
                    ),
                  ),
                ),
                SizedBox(height: 24),

                // Category Legend
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Categories',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12),
                        Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          children: categoryTotals.entries.map((entry) {
                            final color =
                                categoryColors[entry.key] ?? Colors.grey;
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  '${entry.key}: ₹${entry.value.toStringAsFixed(0)}',
                                  style: TextStyle(fontSize: 14),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24),
                Text(
                  'Recent Expenses',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                SizedBox(height: 16),
                ListView.builder(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  itemCount: monthlyExpenses.length,
                  itemBuilder: (context, index) {
                    final expense = monthlyExpenses[index];
                    final categoryColor =
                        categoryColors[expense.category] ?? Colors.grey;
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: categoryColor.withOpacity(0.2),
                          child: Icon(Icons.attach_money, color: categoryColor),
                        ),
                        title: Text(expense.description),
                        subtitle: Text(
                          '${expense.category} • ${_formatDate(expense.date)}',
                          style: TextStyle(color: categoryColor),
                        ),
                        trailing: Text(
                          '₹${expense.amount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: categoryColor,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showSetSavingsGoalDialog(
      BuildContext context, BudgetService budgetService) {
    final controller = TextEditingController(
      text: budgetService.budget.savingsGoal.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Set Savings Goal'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Enter your savings goal',
            prefixText: '₹',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final newGoal = double.tryParse(controller.text);
              if (newGoal != null) {
                budgetService.setSavingsGoal(newGoal);
                Navigator.pop(context);
              }
            },
            child: Text('Save'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
