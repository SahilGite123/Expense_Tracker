import 'package:flutter/foundation.dart';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/expense.dart';
import '../models/transaction.dart' as app_transaction;

class Room {
  final String id;
  final String name;
  final String code;
  final List<Member> members;
  final List<GroupExpense> expenses;
  final DateTime createdAt;
  bool isSettled;
  double walletBalance; // Total amount in the room's wallet

  Room({
    required this.id,
    required this.name,
    required this.code,
    required this.members,
    required this.expenses,
    required this.createdAt,
    this.isSettled = false,
    this.walletBalance = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'members': members.map((m) => m.toJson()).toList(),
      'expenses': expenses.map((e) => e.toJson()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'isSettled': isSettled,
      'walletBalance': walletBalance,
    };
  }

  factory Room.fromJson(Map<String, dynamic> json) {
    return Room(
      id: json['id'],
      name: json['name'],
      code: json['code'],
      members:
          (json['members'] as List).map((m) => Member.fromJson(m)).toList(),
      expenses: (json['expenses'] as List)
          .map((e) => GroupExpense.fromJson(e))
          .toList(),
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      isSettled: json['isSettled'] ?? false,
      walletBalance: (json['walletBalance'] ?? 0).toDouble(),
    );
  }

  double get totalExpenses =>
      expenses.fold(0, (sum, expense) => sum + expense.amount);

  bool get needsSettlement => members.any((member) => member.balance != 0);

  // Calculate how much each member needs to deposit
  Map<String, double> get requiredDeposits {
    final Map<String, double> deposits = {};
    for (var member in members) {
      if (member.balance < 0) {
        deposits[member.id] = -member.balance;
      }
    }
    return deposits;
  }

  // Check if all required deposits are made
  bool get canSettle => walletBalance >= totalExpenses;
}

class Member {
  final String id;
  final String name;
  final String phoneNumber;
  double balance;

  Member({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.balance = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'balance': balance,
    };
  }

  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      id: json['id'],
      name: json['name'],
      phoneNumber: json['phoneNumber'],
      balance: (json['balance'] ?? 0).toDouble(),
    );
  }
}

class GroupExpense {
  final String id;
  final String description;
  final double amount;
  final String paidBy;
  final Map<String, double> splits;
  final DateTime date;

  GroupExpense({
    required this.id,
    required this.description,
    required this.amount,
    required this.paidBy,
    required this.splits,
    required this.date,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'description': description,
      'amount': amount,
      'paidBy': paidBy,
      'splits': splits,
      'date': Timestamp.fromDate(date),
    };
  }

  factory GroupExpense.fromJson(Map<String, dynamic> json) {
    return GroupExpense(
      id: json['id'],
      description: json['description'],
      amount: (json['amount'] ?? 0).toDouble(),
      paidBy: json['paidBy'],
      splits: Map<String, double>.from(json['splits']),
      date: (json['date'] as Timestamp).toDate(),
    );
  }
}

class GroupService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  List<Room> _rooms = [];
  Room? _currentRoom;
  List<Expense> _personalExpenses = [];
  List<app_transaction.Transaction> _transactions = [];
  String? _currentUserId;
  String? _currentUserName;

  List<Room> get rooms => _rooms;
  Room? get currentRoom => _currentRoom;
  List<Expense> get personalExpenses => _personalExpenses;
  List<app_transaction.Transaction> get transactions => _transactions;
  String? get currentUserId => _currentUserId;
  String? get currentUserName => _currentUserName;

  // Initialize and listen to rooms
  Future<void> init() async {
    final user = _auth.currentUser;
    if (user == null) return;

    // Listen to rooms where user is a member
    _firestore
        .collection('rooms')
        .where('members', arrayContains: {'userId': user.uid})
        .snapshots()
        .listen((snapshot) {
          _rooms = snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return Room.fromJson(data);
          }).toList();
          notifyListeners();
        });

    // Load personal expenses
    await loadPersonalExpenses();

    // Load transactions
    await loadTransactions();
  }

  // Personal Expenses Methods
  Future<void> loadPersonalExpenses() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final snapshot = await _firestore
        .collection('expenses')
        .where('paidBy.userId', isEqualTo: user.uid)
        .orderBy('date', descending: true)
        .get();

    _personalExpenses = snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return Expense.fromJson(data);
    }).toList();
    notifyListeners();
  }

  Future<void> addPersonalExpense({
    required String description,
    required double amount,
    required String category,
    required DateTime date,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final expense = {
      'description': description,
      'amount': amount,
      'paidBy': {
        'userId': user.uid,
        'name': user.displayName ?? 'Unknown',
      },
      'splitAmong': [
        {
          'userId': user.uid,
          'name': user.displayName ?? 'Unknown',
          'amount': amount,
        }
      ],
      'category': category,
      'date': date,
      'createdAt': FieldValue.serverTimestamp(),
    };

    await _firestore.collection('expenses').add(expense);
    await loadPersonalExpenses();
  }

  // Transaction Methods
  Future<void> loadTransactions() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final snapshot = await _firestore
        .collection('transactions')
        .where('fromUser.userId', isEqualTo: user.uid)
        .orderBy('date', descending: true)
        .get();

    _transactions = snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return app_transaction.Transaction.fromJson(data);
    }).toList();
    notifyListeners();
  }

  Future<void> addTransaction({
    required String roomId,
    required String toUserId,
    required String toUserName,
    required double amount,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final transaction = {
      'roomId': roomId,
      'fromUser': {
        'userId': user.uid,
        'name': user.displayName ?? 'Unknown',
      },
      'toUser': {
        'userId': toUserId,
        'name': toUserName,
      },
      'amount': amount,
      'date': FieldValue.serverTimestamp(),
      'status': 'pending',
    };

    await _firestore.collection('transactions').add(transaction);
    await loadTransactions();
  }

  void setCurrentRoom(Room room) {
    _currentRoom = room;
    notifyListeners();
  }

  // Initialize and listen to rooms
  Future<void> initRooms() async {
    if (_currentUserId == null) return;

    // Listen to rooms where the current user is a member
    _firestore.collection('rooms').snapshots().listen((snapshot) {
      _rooms.clear();
      for (var doc in snapshot.docs) {
        try {
          final room = Room.fromJson(doc.data());
          // Only add rooms where the current user is a member
          if (room.members.any((m) => m.id == _currentUserId)) {
            _rooms.add(room);
            // Update current room if needed
            if (_currentRoom?.id == room.id) {
              _currentRoom = room;
            }
          }
        } catch (e) {
          print('Error parsing room data: $e');
        }
      }
      notifyListeners();
    }, onError: (error) {
      print('Error listening to rooms: $error');
    });
  }

  void setCurrentUser(String userId, String userName) {
    _currentUserId = userId;
    _currentUserName = userName;
    initRooms();
    notifyListeners();
  }

  Future<Room?> createRoom(String name) async {
    if (_currentUserId == null || _currentUserName == null) return null;

    final code = _generateRoomCode();
    final member = Member(
      id: _currentUserId!,
      name: _currentUserName!,
      phoneNumber: 'current_user_phone',
      balance: 0.0,
    );

    final room = Room(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      code: code,
      members: [member],
      expenses: [],
      createdAt: DateTime.now(),
    );

    try {
      // Save to Firestore
      await _firestore.collection('rooms').doc(room.id).set(room.toJson());
      _currentRoom = room;
      notifyListeners();
      return room;
    } catch (e) {
      print('Error creating room: $e');
      return null;
    }
  }

  Future<bool> joinRoom(String code) async {
    if (_currentUserId == null || _currentUserName == null) return false;

    try {
      // Query Firestore for the room
      final roomQuery = await _firestore
          .collection('rooms')
          .where('code', isEqualTo: code.toUpperCase())
          .limit(1)
          .get();

      if (roomQuery.docs.isEmpty) {
        print('Room not found with code: $code');
        return false;
      }

      final roomDoc = roomQuery.docs.first;
      final roomData = roomDoc.data();
      roomData['id'] = roomDoc.id;
      final room = Room.fromJson(roomData);

      // Check if already a member
      if (room.members.any((member) => member.id == _currentUserId)) {
        print('User is already a member of this room');
        return false;
      }

      // Add new member
      final newMember = Member(
        id: _currentUserId!,
        name: _currentUserName!,
        phoneNumber: 'current_user_phone',
        balance: 0.0,
      );

      // Add to local room object
      room.members.add(newMember);

      // Update Firestore with the complete room data
      await _firestore.collection('rooms').doc(room.id).update({
        'members': room.members.map((m) => m.toJson()).toList(),
      });

      // Update local state
      _currentRoom = room;
      final index = _rooms.indexWhere((r) => r.id == room.id);
      if (index != -1) {
        _rooms[index] = room;
      } else {
        _rooms.add(room);
      }

      notifyListeners();
      return true;
    } catch (e) {
      print('Error joining room: $e');
      return false;
    }
  }

  String _generateRoomCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    final code =
        List.generate(6, (index) => chars[random.nextInt(chars.length)]).join();
    return code;
  }

  Future<void> addExpense(String roomId, GroupExpense expense) async {
    try {
      final roomDoc = await _firestore.collection('rooms').doc(roomId).get();
      if (!roomDoc.exists) return;

      final room = Room.fromJson(roomDoc.data()!);
      room.expenses.add(expense);
      room.isSettled = false;

      // Update member balances
      final payer = room.members.firstWhere((m) => m.id == expense.paidBy);
      payer.balance += expense.amount;

      expense.splits.forEach((memberId, amount) {
        final member = room.members.firstWhere((m) => m.id == memberId);
        member.balance -= amount;
      });

      // Update Firestore
      await _firestore.collection('rooms').doc(roomId).update(room.toJson());

      // Update local state
      if (_currentRoom?.id == roomId) {
        _currentRoom = room;
      }
      final index = _rooms.indexWhere((r) => r.id == roomId);
      if (index != -1) {
        _rooms[index] = room;
      }

      notifyListeners();
    } catch (e) {
      print('Error adding expense: $e');
    }
  }

  Future<bool> addMember(String roomId, String name, String phoneNumber) async {
    try {
      final roomDoc = await _firestore.collection('rooms').doc(roomId).get();
      if (!roomDoc.exists) return false;

      final roomData = roomDoc.data()!;
      final room = Room.fromJson(roomData);

      // Check if member with same phone number already exists
      if (room.members.any((member) => member.phoneNumber == phoneNumber)) {
        return false;
      }

      // Create new member
      final newMember = Member(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        phoneNumber: phoneNumber,
        balance: 0.0,
      );

      // Add to local room object
      room.members.add(newMember);

      // Update Firestore with the complete room data
      await _firestore.collection('rooms').doc(roomId).update({
        'members': room.members.map((m) => m.toJson()).toList(),
      });

      // Update local state
      if (_currentRoom?.id == roomId) {
        _currentRoom = room;
      }

      final index = _rooms.indexWhere((r) => r.id == roomId);
      if (index != -1) {
        _rooms[index] = room;
      } else {
        _rooms.add(room);
      }

      notifyListeners();
      return true;
    } catch (e) {
      print('Error adding member: $e');
      return false;
    }
  }

  List<String> calculateSettlements(String roomId) {
    try {
      final room = _rooms.firstWhere((room) => room.id == roomId);
      final balances = <String, double>{};
      final transactions = <String>[];

      // Initialize balances for all members
      for (var member in room.members) {
        balances[member.id] = member.balance;
      }

      // Check if there are any non-zero balances
      if (balances.values.every((balance) => balance == 0)) {
        return []; // No settlements needed
      }

      // Helper function to get the person who owes the most
      String getMaxDebit(Map<String, double> balance) {
        return balance.entries
            .where((entry) => entry.value < 0)
            .reduce((a, b) => a.value < b.value ? a : b)
            .key;
      }

      // Helper function to get the person who is owed the most
      String getMaxCredit(Map<String, double> balance) {
        return balance.entries
            .where((entry) => entry.value > 0)
            .reduce((a, b) => a.value > b.value ? a : b)
            .key;
      }

      while (true) {
        // Find the maximum debit and credit
        final debtors =
            balances.entries.where((entry) => entry.value < 0).toList();
        final creditors =
            balances.entries.where((entry) => entry.value > 0).toList();

        if (debtors.isEmpty || creditors.isEmpty) {
          break; // No more settlements needed
        }

        final debtor = debtors.reduce((a, b) => a.value < b.value ? a : b);
        final creditor = creditors.reduce((a, b) => a.value > b.value ? a : b);

        // Minimum amount that can be transferred to settle either debtor or creditor
        final amount = min(-debtor.value, creditor.value);

        // Get member names for the transaction message
        final debtorName =
            room.members.firstWhere((m) => m.id == debtor.key).name;
        final creditorName =
            room.members.firstWhere((m) => m.id == creditor.key).name;

        // Record transaction
        transactions.add(
            '$debtorName pays $creditorName ₹${amount.toStringAsFixed(2)}');

        // Update balances
        balances[debtor.key] = debtor.value + amount;
        balances[creditor.key] = creditor.value - amount;
      }

      return transactions;
    } catch (e) {
      print('Error calculating settlements: $e');
      return ['Error calculating settlements. Please try again.'];
    }
  }

  void markSettlementsAsCompleted(String roomId) {
    final room = _rooms.firstWhere((room) => room.id == roomId);

    // Reset all member balances to 0
    for (var member in room.members) {
      member.balance = 0;
    }

    room.isSettled = true;
    notifyListeners();
  }

  // Add deposit to room wallet
  bool addDeposit(String roomId, String memberId, double amount) {
    try {
      final room = _rooms.firstWhere((r) => r.id == roomId);
      final member = room.members.firstWhere((m) => m.id == memberId);

      // Check if member owes money
      if (member.balance >= 0) {
        return false; // Member doesn't need to deposit
      }

      // Add to wallet
      room.walletBalance += amount;

      // Update member's balance
      member.balance += amount;

      // If all deposits are made, trigger settlement
      if (room.canSettle) {
        processSettlement(room);
      }

      notifyListeners();
      return true;
    } catch (e) {
      print('Error adding deposit: $e');
      return false;
    }
  }

  // Process settlement using wallet balance
  void processSettlement(Room room) {
    // Sort members by balance (highest to lowest)
    final sortedMembers = List<Member>.from(room.members)
      ..sort((a, b) => b.balance.compareTo(a.balance));

    // Distribute money to members who are owed
    for (var member in sortedMembers) {
      if (member.balance > 0) {
        // Transfer money from wallet to member
        final amount = member.balance;
        member.balance = 0;
        room.walletBalance -= amount;
      }
    }

    room.isSettled = true;
    notifyListeners();
  }

  // Get member's required deposit amount
  double? getRequiredDeposit(String roomId, String memberId) {
    try {
      final room = _rooms.firstWhere((r) => r.id == roomId);
      return room.requiredDeposits[memberId];
    } catch (e) {
      return null;
    }
  }

  // Get room's wallet balance
  double getWalletBalance(String roomId) {
    try {
      final room = _rooms.firstWhere((r) => r.id == roomId);
      return room.walletBalance;
    } catch (e) {
      return 0;
    }
  }
}
