import 'package:flutter/material.dart';
import '../models/transaction.dart';

class TransactionCard extends StatelessWidget {
  final Transaction transaction;

  const TransactionCard({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF1E293B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Transaction #${transaction.id}",
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Amount: \$${transaction.amount.toStringAsFixed(2)}",
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 4),
            Text(
              "Sender: ${transaction.senderId ?? '-'}",
              style: const TextStyle(color: Colors.white54),
            ),
            Text(
              "Receiver: ${transaction.receiverId ?? '-'}",
              style: const TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  transaction.status == "completed"
                      ? Icons.check_circle
                      : Icons.pending,
                  color: transaction.status == "completed"
                      ? Colors.greenAccent
                      : Colors.orangeAccent,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  "Status: ${transaction.status}",
                  style: TextStyle(
                    color: transaction.status == "completed"
                        ? Colors.greenAccent
                        : Colors.orangeAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              "Date: ${transaction.createdAt}",
              style: const TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
