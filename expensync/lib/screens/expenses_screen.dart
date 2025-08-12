import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/budget_service.dart';
import '../models/expense.dart';

class ExpensesScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Expenses Overview'),
      ),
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

          // Create pie chart data
          final pieChartData = categoryTotals.entries.map((entry) {
            return PieChartSectionData(
              value: entry.value,
              title: '${entry.key}\n\$${entry.value.toStringAsFixed(2)}',
              radius: 100,
              titleStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            );
          }).toList();

          return SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly Expenses',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                SizedBox(height: 16),
                Container(
                  height: 300,
                  child: PieChart(
                    PieChartData(
                      sections: pieChartData,
                      sectionsSpace: 2,
                    ),
                  ),
                ),
                SizedBox(height: 24),
                Text(
                  'Expenses List',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                SizedBox(height: 16),
                ListView.builder(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  itemCount: monthlyExpenses.length,
                  itemBuilder: (context, index) {
                    final expense = monthlyExpenses[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(Icons.attach_money),
                        title: Text(expense.description),
                        subtitle: Text(
                          '${expense.category} • ${_formatDate(expense.date)}',
                        ),
                        trailing: Text(
                          '\$${expense.amount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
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

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
