import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../models/user.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
class DepositGenerateTokenPage extends StatefulWidget {
  final User currentUser;

  const DepositGenerateTokenPage({Key? key, required this.currentUser}) : super(key: key);

  @override
  _DepositGenerateTokenPageState createState() => _DepositGenerateTokenPageState();
}

class _DepositGenerateTokenPageState extends State<DepositGenerateTokenPage> {
  final TextEditingController amountController = TextEditingController();
  String token = '';
  bool isLoading = false;


// inside your _DepositGenerateTokenPageState class
void generateToken() async {
  if (amountController.text.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Please enter a deposit amount")),
    );
    return;
  }

  setState(() => isLoading = true);

  try {
    final amount = double.tryParse(amountController.text);
    if (amount == null) throw Exception("Invalid amount");

    final response = await http.post(
      Uri.parse('http://127.0.0.1:5000/tokens/generate_token'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'user_id': widget.currentUser.id, 'amount': amount}),
    );

    final data = jsonDecode(response.body);
    if (data['status'] == 'success') {
      setState(() {
        token = data['token'];
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(data['message'] ?? "Error generating token")),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Error: ${e.toString()}")),
    );
  } finally {
    setState(() => isLoading = false);
  }
}


  Widget buildDepositCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF10B981), Color(0xFF059669)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet, size: 36, color: Colors.white),
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              controller: amountController,
              style: const TextStyle(color: Colors.white),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Deposit Amount',
                labelStyle: TextStyle(color: Colors.white70),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTokenCard() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: token.isEmpty
          ? const SizedBox.shrink()
          : Container(
              key: ValueKey(token),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.amberAccent, width: 1),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.token, color: Colors.amberAccent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          token,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy, color: Colors.white70),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: token));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Token copied to clipboard")),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  QrImageView(
                    data: token,
                    version: QrVersions.auto,
                    size: 160,
                    backgroundColor: Colors.white,
                  ),
                ],
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        title: const Text(
          'Deposit / Generate Token',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            buildDepositCard(),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF334155),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: generateToken,
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Generate Token',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
              ),
            ),
            const SizedBox(height: 20),
            buildTokenCard(),
          ],
        ),
      ),
    );
  }
}
