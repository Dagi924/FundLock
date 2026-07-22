import 'dart:io';

class Transaction {
  final int id;
  final int? senderId;
  final int? receiverId;
  final double amount;
  final String status;
  final DateTime createdAt;

  Transaction({
    required this.id,
    this.senderId,
    this.receiverId,
    required this.amount,
    required this.status,
    required this.createdAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;

    try {
      parsedDate = HttpDate.parse(json['created_at']);
    } catch (_) {
      parsedDate = DateTime.now();
    }

    return Transaction(
      id: json['id'],
      senderId: json['sender_id'],
      receiverId: json['receiver_id'],
      amount: double.tryParse(json['amount'].toString()) ?? 0.0,
      status: json['status'],
      createdAt: parsedDate,
    );
  }
}