import 'package:cloud_firestore/cloud_firestore.dart';

class Transaction {
  final String id;
  final String roomId;
  final Map<String, dynamic> fromUser;
  final Map<String, dynamic> toUser;
  final double amount;
  final DateTime date;
  final String status;

  Transaction({
    required this.id,
    required this.roomId,
    required this.fromUser,
    required this.toUser,
    required this.amount,
    required this.date,
    required this.status,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String,
      roomId: json['roomId'] as String,
      fromUser: json['fromUser'] as Map<String, dynamic>,
      toUser: json['toUser'] as Map<String, dynamic>,
      amount: (json['amount'] as num).toDouble(),
      date: (json['date'] as Timestamp).toDate(),
      status: json['status'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'roomId': roomId,
      'fromUser': fromUser,
      'toUser': toUser,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'status': status,
    };
  }
}
