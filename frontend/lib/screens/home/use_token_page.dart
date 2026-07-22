import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../models/user.dart';
import '../../services/api_service.dart';

class UseTokenPage extends StatefulWidget {
  final User currentUser;

  const UseTokenPage({Key? key, required this.currentUser}) : super(key: key);

  @override
  _UseTokenPageState createState() => _UseTokenPageState();
}

class _UseTokenPageState extends State<UseTokenPage> {
  final TextEditingController tokenController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  String statusMessage = '';
  bool isLoading = false;
  bool isBalanceLoading = true;
  bool showScanner = false;
  double currentBalance = 0.0;

  final MobileScannerController scannerController = MobileScannerController();

  @override
  void initState() {
    super.initState();
    fetchUserBalance(); // Fetch balance when page loads
  }

  /// --- Fetch latest balance from backend ---
  Future<void> fetchUserBalance() async {
    setState(() => isBalanceLoading = true);
    try {
      final response = await ApiService.getUser(widget.currentUser.id);
      if (response['status'] == 'success' && response['user'] != null) {
        setState(() {
          currentBalance = response['user'].balance;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch balance: $e')),
      );
    } finally {
      setState(() => isBalanceLoading = false);
    }
  }

  /// --- Use token via ApiService ---
  void useToken() async {
    if (tokenController.text.isEmpty || amountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter both token and amount")),
      );
      return;
    }

    final amount = double.tryParse(amountController.text.trim());
    if (amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid amount entered")),
      );
      return;
    }

    setState(() {
      isLoading = true;
      statusMessage = '';
    });

    try {
      final data = await ApiService.useToken(
        userId: widget.currentUser.id,
        token: tokenController.text.trim(),
        amount: amount,
      );

      if (data['status'] == 'pending') {
        setState(() {
          statusMessage = '✅ Transaction successful: ${data['message'] ?? ''}';
          if (data.containsKey('balance')) {
            currentBalance = data['balance'];
          }
        });
      } else if (data['status'] == 'used') {
        setState(() {
          statusMessage = '⚠️ Token has already been used: ${data['message'] ?? ''}';
        });
      } else {
        setState(() {
          statusMessage = 'ℹ️ ${data['message'] ?? 'Unknown status'}';
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  /// --- Scan QR from gallery (not fully implemented yet) ---
  Future<void> scanFromFile() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("QR scanning from file not yet implemented")),
      );
    }
  }

  Widget buildScannerOverlay() {
    if (!showScanner) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          MobileScanner(
            controller: scannerController,
            onDetect: (capture) {
              final barcode = capture.barcodes.first;
              final String? code = barcode.rawValue;
              if (code != null && code.isNotEmpty) {
                scannerController.stop();
                setState(() {
                  tokenController.text = code;
                  showScanner = false;
                });
                useToken(); // Automatically use token after scanning
              }
            },
          ),
          Positioned(
            top: 40,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 32),
              onPressed: () {
                scannerController.stop();
                setState(() => showScanner = false);
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    scannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          appBar: AppBar(
            backgroundColor: const Color(0xFF1E293B),
            elevation: 0,
            title: const Text(
              'Use Token for Transaction',
              style: TextStyle(color: Colors.white),
            ),
            centerTitle: true,
          ),
          body: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                Text(
                  'Balance: ${isBalanceLoading ? "Loading..." : "\$${currentBalance.toStringAsFixed(2)}"}',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: tokenController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Enter Token',
                    labelStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: const Color(0xFF334155),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.qr_code_scanner, color: Colors.white70),
                          onPressed: () => setState(() => showScanner = true),
                        ),
                        IconButton(
                          icon: const Icon(Icons.image, color: Colors.white70),
                          onPressed: scanFromFile,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: amountController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Amount',
                    labelStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: const Color(0xFF334155),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF334155),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: useToken,
                    child: isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Submit Transaction',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                if (statusMessage.isNotEmpty)
                  Text(
                    statusMessage,
                    style: const TextStyle(fontSize: 18, color: Colors.greenAccent),
                  ),
              ],
            ),
          ),
        ),
        buildScannerOverlay(),
      ],
    );
  }
}
