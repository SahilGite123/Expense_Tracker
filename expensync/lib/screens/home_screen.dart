import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'budget_analysis_screen.dart';
import 'add_expense_screen.dart';
import '../services/budget_service.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 1000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _slideAnimation = Tween<Offset>(
      begin: Offset(0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showInitialSetupDialog();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
          title: Text('Welcome to AI Budget Analyzer'),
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
                                    hintText: 'e.g., Rent, Insurance, Tax',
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

                // Calculate total fixed expenses (using monthly amounts)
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

  void _checkSpendingAlerts(BuildContext context, BudgetService budgetService) {
    if (budgetService.isSpendingThreateningSavings()) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Savings Alert'),
          content: Text(
            'Your current spending is threatening your savings goal! Consider reducing expenses to ensure you meet your savings target.',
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
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacementNamed(context, '/');
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          title: Text('AI Budget Analyzer'),
          elevation: 0,
          backgroundColor: Colors.blue,
          leading: IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: () => Navigator.pushReplacementNamed(context, '/'),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.notifications),
              onPressed: () {
                // TODO: Implement notifications
              },
            ),
          ],
        ),
        body: Consumer<BudgetService>(
          builder: (context, budgetService, child) {
            final monthlyIncome = budgetService.budget.limit;
            final spendingLimit = budgetService.getSpendingLimit();
            final totalSpending = budgetService.getTotalSpending();
            final savingsGoal = budgetService.budget.savingsGoal;
            final fixedExpenses = budgetService.budget.fixedExpenses;

            // Calculate progress values based on spending limit
            final spendingProgress =
                spendingLimit > 0 ? totalSpending / spendingLimit : 0.0;
            final savingsProgress =
                spendingLimit > 0 ? savingsGoal / spendingLimit : 0.0;
            final fixedExpensesProgress =
                spendingLimit > 0 ? fixedExpenses / spendingLimit : 0.0;

            // Ensure progress bars don't exceed 100%
            final totalProgress =
                spendingProgress + savingsProgress + fixedExpensesProgress;
            final scale = totalProgress > 1 ? 1 / totalProgress : 1;

            final adjustedSpendingProgress = spendingProgress * scale;
            final adjustedSavingsProgress = savingsProgress * scale;
            final adjustedFixedExpensesProgress = fixedExpensesProgress * scale;

            // Check for spending alerts
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _checkSpendingAlerts(context, budgetService);
            });

            return SingleChildScrollView(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.all(20),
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
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildInfoCard(
                                  'Income',
                                  '₹${monthlyIncome.toStringAsFixed(2)}',
                                  Colors.white,
                                  Icons.account_balance_wallet,
                                ),
                                _buildInfoCard(
                                  'Spending Limit',
                                  '₹${spendingLimit.toStringAsFixed(2)}',
                                  Colors.white,
                                  Icons.credit_card,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.all(20),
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
                            SizedBox(height: 20),
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.1),
                                    spreadRadius: 1,
                                    blurRadius: 10,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      return Stack(
                                        children: [
                                          Container(
                                            height: 30,
                                            width: constraints.maxWidth,
                                            decoration: BoxDecoration(
                                              color: Colors.grey[200],
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                            ),
                                          ),
                                          Container(
                                            height: 30,
                                            width: constraints.maxWidth *
                                                adjustedSavingsProgress,
                                            decoration: BoxDecoration(
                                              color:
                                                  Colors.green.withOpacity(0.3),
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                            ),
                                          ),
                                          Container(
                                            height: 30,
                                            width: constraints.maxWidth *
                                                adjustedFixedExpensesProgress,
                                            decoration: BoxDecoration(
                                              color: Colors.orange
                                                  .withOpacity(0.3),
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                            ),
                                          ),
                                          Container(
                                            height: 30,
                                            width: constraints.maxWidth *
                                                adjustedSpendingProgress,
                                            decoration: BoxDecoration(
                                              color: spendingProgress > 1
                                                  ? Colors.red
                                                  : Colors.blue,
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                  SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _buildProgressIndicator(
                                        'Spent',
                                        totalSpending,
                                        spendingProgress > 1
                                            ? Colors.red
                                            : Colors.blue,
                                        '${(spendingProgress * 100).toStringAsFixed(1)}%',
                                      ),
                                      _buildProgressIndicator(
                                        'Savings Goal',
                                        savingsGoal,
                                        Colors.green,
                                        '${(savingsProgress * 100).toStringAsFixed(1)}%',
                                      ),
                                      _buildProgressIndicator(
                                        'Fixed',
                                        fixedExpenses,
                                        Colors.orange,
                                        '${(fixedExpensesProgress * 100).toStringAsFixed(1)}%',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 20),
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
                                    Icons.add_circle_outline,
                                    Colors.blue,
                                    () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (context) =>
                                                AddExpenseScreen()),
                                      );
                                    },
                                  ),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: _buildActionButton(
                                    'Analysis',
                                    Icons.analytics_outlined,
                                    Colors.green,
                                    () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (context) =>
                                                BudgetAnalysisScreen()),
                                      );
                                    },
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
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildInfoCard(
      String title, String amount, Color color, IconData icon) {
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
              Icon(icon, color: color),
              SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            amount,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator(
      String label, double amount, Color color, String percentage) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
        SizedBox(height: 4),
        Text(
          '₹${amount.toStringAsFixed(2)}',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          percentage,
          style: TextStyle(
            color: color,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
      String label, IconData icon, Color color, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        elevation: 2,
      ),
      child: Column(
        children: [
          Icon(icon, size: 32),
          SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }
}
