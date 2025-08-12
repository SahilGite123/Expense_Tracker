import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/group_service.dart';

class AddGroupExpenseScreen extends StatefulWidget {
  @override
  _AddGroupExpenseScreenState createState() => _AddGroupExpenseScreenState();
}

class _AddGroupExpenseScreenState extends State<AddGroupExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  String _splitType = 'equal';
  Map<String, bool> _selectedMembers = {};
  Map<String, TextEditingController> _customAmounts = {};
  Member? _selectedPayer;

  void _initializeMembersData(Room room) {
    // Initialize selected members map
    for (var member in room.members) {
      if (!_selectedMembers.containsKey(member.id)) {
        _selectedMembers[member.id] = true;
        _customAmounts[member.id] = TextEditingController();
      }
    }
    // Set first member as default payer if not set
    if (_selectedPayer == null && room.members.isNotEmpty) {
      _selectedPayer = room.members.first;
    }
  }

  @override
  void initState() {
    super.initState();
    final groupService = context.read<GroupService>();
    final room = groupService.currentRoom;
    if (room != null) {
      _initializeMembersData(room);
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    _customAmounts.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  void _updateSplitAmounts() {
    if (_splitType == 'equal') {
      final amount = double.tryParse(_amountController.text) ?? 0;
      final selectedCount =
          _selectedMembers.values.where((selected) => selected).length;
      if (selectedCount > 0) {
        final splitAmount = amount / selectedCount;
        _customAmounts.forEach((id, controller) {
          if (_selectedMembers[id] == true) {
            controller.text = splitAmount.toStringAsFixed(2);
          } else {
            controller.text = '0';
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GroupService>(
      builder: (context, groupService, _) {
        final room = groupService.currentRoom;

        if (room == null) {
          return Scaffold(
            appBar: AppBar(
              title: Text('Add Expense'),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            body: Center(
              child: Text('No room selected'),
            ),
          );
        }

        // Update members data whenever room changes
        _initializeMembersData(room);

        return Scaffold(
          appBar: AppBar(
            title: Text('Add Expense'),
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Description Field
                  TextFormField(
                    controller: _descriptionController,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      hintText: 'Enter expense description',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a description';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 20),

                  // Amount Field
                  TextFormField(
                    controller: _amountController,
                    decoration: InputDecoration(
                      labelText: 'Amount',
                      hintText: 'Enter amount',
                      prefixText: '₹',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter an amount';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Please enter a valid amount';
                      }
                      return null;
                    },
                    onChanged: (value) => _updateSplitAmounts(),
                  ),
                  SizedBox(height: 20),

                  // Payer Selection
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Paid by',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 10),
                        DropdownButtonFormField<Member>(
                          value: _selectedPayer,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          items: room.members.map((member) {
                            return DropdownMenuItem(
                              value: member,
                              child: Text(member.name),
                            );
                          }).toList(),
                          onChanged: (Member? value) {
                            setState(() {
                              _selectedPayer = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 20),

                  // Split Type Selection
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Split Type',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: RadioListTile<String>(
                                title: Text('Equal'),
                                value: 'equal',
                                groupValue: _splitType,
                                onChanged: (value) {
                                  setState(() {
                                    _splitType = value!;
                                    _updateSplitAmounts();
                                  });
                                },
                              ),
                            ),
                            Expanded(
                              child: RadioListTile<String>(
                                title: Text('Custom'),
                                value: 'custom',
                                groupValue: _splitType,
                                onChanged: (value) {
                                  setState(() {
                                    _splitType = value!;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 20),

                  // Members Selection
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Split Among',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 10),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: NeverScrollableScrollPhysics(),
                          itemCount: room.members.length,
                          itemBuilder: (context, index) {
                            final member = room.members[index];
                            return Column(
                              children: [
                                CheckboxListTile(
                                  title: Text(member.name),
                                  value: _selectedMembers[member.id] ?? false,
                                  onChanged: (bool? value) {
                                    setState(() {
                                      _selectedMembers[member.id] =
                                          value ?? false;
                                      if (_splitType == 'equal') {
                                        _updateSplitAmounts();
                                      }
                                    });
                                  },
                                ),
                                if (_splitType == 'custom' &&
                                    _selectedMembers[member.id] == true)
                                  Padding(
                                    padding:
                                        EdgeInsets.only(left: 16, right: 16),
                                    child: TextFormField(
                                      controller: _customAmounts[member.id],
                                      decoration: InputDecoration(
                                        labelText: 'Amount for ${member.name}',
                                        prefixText: '₹',
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 20),

                  // Submit Button
                  ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        final groupService = context.read<GroupService>();
                        final room = groupService.currentRoom;

                        if (room != null && _selectedPayer != null) {
                          final expense = GroupExpense(
                            id: DateTime.now()
                                .millisecondsSinceEpoch
                                .toString(),
                            description: _descriptionController.text,
                            amount: double.parse(_amountController.text),
                            paidBy: _selectedPayer!.id,
                            splits: Map.fromEntries(
                              _selectedMembers.entries
                                  .where((entry) => entry.value)
                                  .map((entry) => MapEntry(
                                        entry.key,
                                        double.parse(
                                            _customAmounts[entry.key]!.text),
                                      )),
                            ),
                            date: DateTime.now(),
                          );

                          groupService.addExpense(room.id, expense);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Expense added successfully!'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          Navigator.pop(context);
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                    child: Text('Add Expense'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
