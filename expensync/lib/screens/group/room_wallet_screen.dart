import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/group_service.dart';

class RoomWalletScreen extends StatelessWidget {
  final Room room;

  const RoomWalletScreen({
    Key? key,
    required this.room,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Room Wallet'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Consumer<GroupService>(
        builder: (context, groupService, _) {
          final updatedRoom = groupService.rooms.firstWhere(
            (r) => r.id == room.id,
            orElse: () => room,
          );
          final currentUserId = groupService.currentUserId;

          return SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Wallet Balance Card
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          'Wallet Balance',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '₹${updatedRoom.walletBalance.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Total Expenses: ₹${updatedRoom.totalExpenses.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 20),

                // Expense History
                Text(
                  'Expense History',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 10),
                ...updatedRoom.expenses.map((expense) {
                  final payer = updatedRoom.members.firstWhere(
                    (m) => m.id == expense.paidBy,
                    orElse: () => Member(
                      id: 'unknown',
                      name: 'Unknown',
                      phoneNumber: '',
                    ),
                  );
                  return Card(
                    margin: EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.orange.withOpacity(0.1),
                        child: Icon(Icons.payments, color: Colors.orange),
                      ),
                      title: Text(expense.description),
                      subtitle: Text(
                        'Paid by ${payer.name} • ${expense.date.toString().split(' ')[0]}',
                      ),
                      trailing: Text(
                        '₹${expense.amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ),
                  );
                }).toList(),
                SizedBox(height: 20),

                // Required Deposits Section
                Text(
                  'Required Deposits',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 10),
                ...updatedRoom.members.map((member) {
                  final requiredAmount =
                      updatedRoom.requiredDeposits[member.id];
                  if (requiredAmount == null || requiredAmount == 0)
                    return SizedBox.shrink();

                  return Card(
                    margin: EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.blue.withOpacity(0.1),
                        child: Icon(Icons.person, color: Colors.blue),
                      ),
                      title: Text(member.name),
                      subtitle: Text(
                        'Required: ₹${requiredAmount.toStringAsFixed(2)}',
                      ),
                      trailing: member.id == currentUserId
                          ? ElevatedButton(
                              onPressed: () => _showDepositDialog(
                                  context, member, requiredAmount),
                              child: Text('Deposit'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                              ),
                            )
                          : null,
                    ),
                  );
                }).toList(),
                SizedBox(height: 20),

                // Settlement Status
                if (updatedRoom.canSettle)
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'All required deposits are made! Click below to process settlement.',
                            style: TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (updatedRoom.canSettle) SizedBox(height: 16),
                if (updatedRoom.canSettle)
                  ElevatedButton.icon(
                    onPressed: () {
                      groupService.processSettlement(updatedRoom);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Settlement processed successfully!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    icon: Icon(Icons.payments),
                    label: Text('Process Settlement'),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showDepositDialog(
      BuildContext context, Member member, double requiredAmount) {
    final amountController =
        TextEditingController(text: requiredAmount.toString());
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add Deposit'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${member.name} needs to deposit ₹${requiredAmount.toStringAsFixed(2)}',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: amountController,
                decoration: InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₹',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null) {
                    return 'Please enter a valid amount';
                  }
                  if (amount <= 0) {
                    return 'Amount must be greater than 0';
                  }
                  if (amount > requiredAmount) {
                    return 'Amount cannot exceed required deposit';
                  }
                  return null;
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
                final groupService = context.read<GroupService>();
                final success =
                    groupService.addDeposit(room.id, member.id, amount);

                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Deposit added successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to add deposit'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
                Navigator.pop(context);
              }
            },
            child: Text('Add Deposit'),
          ),
        ],
      ),
    );
  }
}
