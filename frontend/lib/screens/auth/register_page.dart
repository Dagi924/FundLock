import 'dart:io' show File;
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/api_service.dart';
import 'login_page.dart';
import '../../widgets/custom_button.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  String role = 'raiser';

  File? tradePermitFile;
  Uint8List? tradePermitBytes;
  String? tradePermitFilename;

  File? faceImageFile;
  Uint8List? faceImageBytes;
  String? faceImageFilename;

  final ImagePicker _picker = ImagePicker();

  Future<void> pickTradePermit() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png'],
    );

    if (result != null) {
      final file = result.files.single;
      if (kIsWeb) {
        setState(() {
          tradePermitBytes = file.bytes;
          tradePermitFilename = file.name;
        });
      } else if (file.path != null) {
        setState(() {
          tradePermitFile = File(file.path!);
        });
      }
    }
  }

  Future<void> captureFace() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.camera);
    if (image != null) {
      if (kIsWeb) {
        final bytes = await image.readAsBytes();
        setState(() {
          faceImageBytes = bytes;
          faceImageFilename = image.name;
        });
      } else {
        setState(() {
          faceImageFile = File(image.path);
        });
      }
    }
  }

  void register() async {
    if (role == 'receiver' &&
        tradePermitFile == null &&
        tradePermitBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload trade permit for receivers')),
      );
      return;
    }

    if (faceImageFile == null && faceImageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please capture your face image')),
      );
      return;
    }

    final response = await ApiService.registerWithKyc(
      name: nameController.text,
      email: emailController.text,
      password: passwordController.text,
      role: role,
      kycBytes: tradePermitBytes,
      kycFileName: tradePermitFilename,
      faceBytes: faceImageBytes,
      faceFileName: faceImageFilename,
    );

    if (response['status'] == 'success') {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoginPage(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'] ?? 'Registration failed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        title: const Text(
          "Register",
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Card(
          elevation: 10,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          color: const Color(0xFF1E293B),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CircleAvatar(
                  radius: 32,
                  backgroundImage: AssetImage('assets/logo.png'),
                ),
                const SizedBox(height: 12),
                const Text(
                  "FinTrust Onboarding",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const Text(
                  "Verify your identity to get started",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Full Name",
                    labelStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: const Color(0xFF334155),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: emailController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Email",
                    labelStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: const Color(0xFF334155),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Password",
                    labelStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: const Color(0xFF334155),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: const [
                    Icon(Icons.account_circle, color: Colors.white70),
                    SizedBox(width: 8),
                    Text("Select Role", style: TextStyle(color: Colors.white70)),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  dropdownColor: const Color(0xFF334155),
                  value: role,
                  isExpanded: true,
                  style: const TextStyle(color: Colors.white),
                  items: const [
                    DropdownMenuItem(
                      value: 'raiser',
                      child: Text('Fund Raiser'),
                    ),
                    DropdownMenuItem(
                      value: 'receiver',
                      child: Text('Fund Receiver'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      role = value!;
                      if (role == 'raiser') {
                        tradePermitFile = null;
                        tradePermitBytes = null;
                        tradePermitFilename = null;
                      }
                    });
                  },
                ),
                const SizedBox(height: 16),
                if (role == 'receiver')
                  CustomButton(
                    text: tradePermitFile == null && tradePermitBytes == null
                        ? "Upload Trade Permit"
                        : "Trade Permit Selected",
                    onPressed: pickTradePermit,
                  ),
                const SizedBox(height: 12),
                CustomButton(
                  text: faceImageFile == null && faceImageBytes == null
                      ? "Capture Face"
                      : "Face Captured",
                  onPressed: captureFace,
                ),
                const SizedBox(height: 24),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  height: 1,
                  color: Colors.white24,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                ),
                CustomButton(text: "Register", onPressed: register),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Biometric onboarding coming soon")),
                    );
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.fingerprint, color: Colors.white70),
                      SizedBox(width: 8),
                      Text("Use fingerprint", style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Or sign up with",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.facebook, color: Colors.blueAccent),
                      onPressed: () {},
                    ),                    IconButton(
                      icon: const Icon(Icons.apple, color: Colors.white),
                      onPressed: () {},
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      PageRouteBuilder(
                        pageBuilder: (_, __, ___) => const LoginPage(),
                        transitionsBuilder: (_, animation, __, child) {
                          return FadeTransition(opacity: animation, child: child);
                        },
                      ),
                    );
                  },
                  child: const Text(
                    "Already have an account? Login",
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
