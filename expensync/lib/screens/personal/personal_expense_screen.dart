import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/budget_service.dart';
import '../../models/expense.dart';
import '../budget_analysis_screen.dart';
import 'package:fl_chart/fl_chart.dart';

class PersonalExpenseScreen extends StatefulWidget {
  @override
  _PersonalExpenseScreenState createState() => _PersonalExpenseScreenState();
}

class _PersonalExpenseScreenState extends State<PersonalExpenseScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final budgetService = Provider.of<BudgetService>(context, listen: false);
      if (budgetService.budget.limit == 1000.0) {
        // Default value
        _showInitialSetupDialog();
      }
    });
  }

  void _showInitialSetupDialog() {
    final totalBudgetController = TextEditingController();
    final savingsGoalController = TextEditingController();
    final List<Map<String, dynamic>> fixedExpenseControllers = [
      {
        'name': TextEditingController(),
        'amount': TextEditingController(),
        'isYearly': false,
        'monthlyAmount': 0.0,
      },
    ];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Welcome to Budget Manager'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: totalBudgetController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Monthly Income',
                    prefixText: '₹',
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'Fixed Expenses',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                ...fixedExpenseControllers.map((controller) => Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: controller['name'],
                                  decoration: InputDecoration(
                                    labelText: 'Expense Name',
                                    hintText: 'e.g., Rent, Insurance',
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: controller['amount'],
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: 'Amount',
                                    prefixText: '₹',
                                  ),
                                  onChanged: (value) {
                                    final amount = double.tryParse(value) ?? 0;
                                    if (controller['isYearly']) {
                                      controller['monthlyAmount'] = amount / 12;
                                    } else {
                                      controller['monthlyAmount'] = amount;
                                    }
                                    setState(() {});
                                  },
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.delete),
                                onPressed: () {
                                  setState(() {
                                    fixedExpenseControllers.remove(controller);
                                  });
                                },
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Text('Yearly Expense'),
                                    Switch(
                                      value: controller['isYearly'],
                                      onChanged: (value) {
                                        setState(() {
                                          controller['isYearly'] = value;
                                          final amount = double.tryParse(
                                                  controller['amount']!.text) ??
                                              0;
                                          if (value) {
                                            controller['monthlyAmount'] =
                                                amount / 12;
                                          } else {
                                            controller['monthlyAmount'] =
                                                amount;
                                          }
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              if (controller['monthlyAmount'] > 0)
                                Text(
                                  'Monthly: ₹${controller['monthlyAmount'].toStringAsFixed(2)}',
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    )),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      fixedExpenseControllers.add({
                        'name': TextEditingController(),
                        'amount': TextEditingController(),
                        'isYearly': false,
                        'monthlyAmount': 0.0,
                      });
                    });
                  },
                  icon: Icon(Icons.add),
                  label: Text('Add Another Fixed Expense'),
                ),
                SizedBox(height: 16),
                TextField(
                  controller: savingsGoalController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Monthly Savings Goal',
                    prefixText: '₹',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                final totalBudget =
                    double.tryParse(totalBudgetController.text) ?? 0;
                final savingsGoal =
                    double.tryParse(savingsGoalController.text) ?? 0;

                // Calculate total fixed expenses
                double totalFixedExpenses = 0;
                for (var controller in fixedExpenseControllers) {
                  if (controller['monthlyAmount'] > 0) {
                    totalFixedExpenses += controller['monthlyAmount'];
                  }
                }

                if (totalBudget > 0 &&
                    totalFixedExpenses >= 0 &&
                    savingsGoal >= 0) {
                  context.read<BudgetService>().setInitialBudget(
                        totalBudget,
                        totalFixedExpenses,
                        savingsGoal,
                      );
                  Navigator.pop(context);
                }
              },
              child: Text('Start'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BudgetService>(
      builder: (context, budgetService, _) {
        final monthlyIncome = budgetService.budget.limit;
        final spendingLimit = budgetService.getSpendingLimit();
        final totalSpent = budgetService.getTotalSpending();
        final savingsGoal = budgetService.budget.savingsGoal;
        final fixedExpenses = budgetService.budget.fixedExpenses;
        final currentSavings = budgetService.budget.currentSavings;
        final remainingBudget = spendingLimit - totalSpent;

        // Check if close to savings goal
        if (remainingBudget < savingsGoal + 1000 && remainingBudget > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showSavingsGoalAlert(context);
          });
        }

        return Scaffold(
          appBar: AppBar(
            title: Text('AI Budget Analyzer'),
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: Icon(Icons.notifications),
                onPressed: () {
                  // Show notifications
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Monthly Overview Section
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Monthly Overview',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildOverviewCard(
                            'Income',
                            '₹${monthlyIncome.toStringAsFixed(2)}',
                            Icons.account_balance_wallet,
                          ),
                          _buildOverviewCard(
                            'Spending Limit',
                            '₹${spendingLimit.toStringAsFixed(2)}',
                            Icons.credit_card,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Budget Progress Section
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Budget Progress',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 16),
                      Container(
                        height: 24,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            children: [
                              // Fixed Expenses (Gray)
                              LinearProgressIndicator(
                                value: fixedExpenses / monthlyIncome,
                                backgroundColor: Colors.grey[200],
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.grey[400]!),
                                minHeight: 24,
                              ),
                              // Savings Goal (Peach)
                              LinearProgressIndicator(
                                value: (fixedExpenses + savingsGoal) /
                                    monthlyIncome,
                                backgroundColor: Colors.transparent,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.orange[100]!),
                                minHeight: 24,
                              ),
                              // Spent (Blue)
                              LinearProgressIndicator(
                                value: totalSpent / monthlyIncome,
                                backgroundColor: Colors.transparent,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.blue),
                                minHeight: 24,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildProgressLabel('Spent', totalSpent, Colors.blue),
                          _buildProgressLabel(
                              'Savings Goal', savingsGoal, Colors.orange[100]!),
                          _buildProgressLabel(
                              'Fixed', fixedExpenses, Colors.grey[400]!),
                        ],
                      ),
                    ],
                  ),
                ),

                // Quick Actions Section
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quick Actions',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildActionButton(
                              'Add Expense',
                              Icons.add,
                              Colors.blue,
                              () =>
                                  _showAddExpenseDialog(context, budgetService),
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: _buildActionButton(
                              'Analysis',
                              Icons.analytics,
                              Colors.green,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => BudgetAnalysisScreen(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverviewCard(String title, String amount, IconData icon) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            amount,
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressLabel(String label, double amount, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12),
        ),
        Text(
          '₹${amount.toStringAsFixed(2)}',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon),
          SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }

  void _showSavingsGoalAlert(BuildContext context) {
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
  }

  void _showAddExpenseDialog(
      BuildContext context, BudgetService budgetService) {
    final descriptionController = TextEditingController();
    final amountController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String selectedCategory = 'Food';

    final categories = [
      'Food',
      'Transportation',
      'Housing',
      'Utilities',
      'Entertainment',
      'Healthcare',
      'Shopping',
      'Education',
      'Other'
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add Expense'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: descriptionController,
                decoration: InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a description';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: amountController,
                decoration: InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₹',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
                    return 'Please enter a valid amount';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedCategory,
                decoration: InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: categories.map((String category) {
                  return DropdownMenuItem<String>(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    selectedCategory = newValue;
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final amount = double.parse(amountController.text);
                if (budgetService.wouldExceedBudget(amount)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('This expense would exceed your budget!'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final success = budgetService.addExpense(Expense(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  amount: amount,
                  description: descriptionController.text,
                  category: selectedCategory,
                  date: DateTime.now(),
                  paidBy: {
                    'userId': budgetService.currentUserId ?? 'unknown',
                    'name': budgetService.currentUserName ?? 'Unknown',
                  },
                  splitAmong: [
                    {
                      'userId': budgetService.currentUserId ?? 'unknown',
                      'name': budgetService.currentUserName ?? 'Unknown',
                      'amount': amount,
                    }
                  ],
                  createdAt: DateTime.now(),
                ));

                if (success) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Expense added successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
            child: Text('Add'),
          ),
        ],
      ),
    );
  }
}
