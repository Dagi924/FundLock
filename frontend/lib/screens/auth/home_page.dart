import 'package:flutter/material.dart';
import '../../models/user.dart';
import '../auth/login_page.dart';
import '../home/transaction_detail_page.dart';
import '../home/generate_token_page.dart';
import '../home/use_token_page.dart';
import '../../services/api_service.dart';

class HomePage extends StatefulWidget {
  final User currentUser;

  const HomePage({Key? key, required this.currentUser}) : super(key: key);

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late User currentUser;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    currentUser = widget.currentUser;
    fetchUserBalance();
  }

  /// Fetch latest user data including balance
  Future<void> fetchUserBalance() async {
    try {
      final response = await ApiService.getUser(currentUser.id); // Make sure getUser is implemented
      if (response['status'] == 'success' && response['user'] != null) {
        setState(() {
          currentUser = response['user']; // response['user'] should be a User object
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch balance: $e')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }
void navigateTo(Widget page) async {
  final result = await Navigator.push(
    context,
    PageRouteBuilder(
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    ),
  );

  // If child page indicates balance update, refresh user balance
  if (result == true) {
    fetchUserBalance();
  }
}

  void logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text("Confirm Logout", style: TextStyle(color: Colors.white)),
        content: const Text("Are you sure you want to log out?", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
            onPressed: () => Navigator.pop(context),
          ),
          TextButton(
            child: const Text("Logout", style: TextStyle(color: Colors.redAccent)),
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const LoginPage(),
                  transitionsBuilder: (_, animation, __, child) {
                    return FadeTransition(opacity: animation, child: child);
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Account Summary", style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundImage: AssetImage('assets/avatar.png'),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentUser.name,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    currentUser.role.toUpperCase(),
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
              const Spacer(),
              const Icon(Icons.verified_user, color: Colors.greenAccent),
            ],
          ),
          const SizedBox(height: 16),
          const Text("Balance", style: TextStyle(color: Colors.white54)),
          const SizedBox(height: 4),
          isLoading
              ? const CircularProgressIndicator(color: Colors.white)
              : Text(
                  "\$${currentUser.balance.toStringAsFixed(2)}",
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600),
                ),
        ],
      ),
    );
  }

  Widget buildCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    required List<Color> gradient,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 120,
        margin: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: gradient.last.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            const SizedBox(width: 20),
            Icon(icon, size: 36, color: Colors.white),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ),
            const SizedBox(width: 20),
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
        title: Row(
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundImage: AssetImage('assets/avatar.png'),
            ),
            const SizedBox(width: 12),
            Text(
              "Welcome, ${currentUser.name}",
              style: const TextStyle(fontSize: 18, color: Colors.white),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => logout(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            buildSummaryCard(),
            const SizedBox(height: 20),
            buildCard(
              icon: Icons.list,
              title: "Transaction Details",
              gradient: [Color(0xFF6366F1), Color(0xFF4F46E5)],
              onTap: () => navigateTo(TransactionDetailPage(currentUser: currentUser)),
            ),
            buildCard(
              icon: Icons.attach_money,
              title: "Deposit / Generate Token",
              gradient: [Color(0xFF10B981), Color(0xFF059669)],
              onTap: () => navigateTo(DepositGenerateTokenPage(currentUser: currentUser)),
            ),
            buildCard(
              icon: Icons.payment,
              title: "Enter Token to Make Transaction",
              gradient: [Color(0xFFF59E0B), Color(0xFFD97706)],
              onTap: () => navigateTo(UseTokenPage(currentUser: currentUser)),
            ),
          ],
        ),
      ),
    );
  }
}
