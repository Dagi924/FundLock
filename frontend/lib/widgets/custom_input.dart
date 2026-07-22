import 'package:flutter/material.dart';

class CustomInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool obscure;

  const CustomInput({super.key, required this.controller, required this.label, this.obscure = false});

  @override
  Widget build(BuildContext context) {
    return TextField(controller: controller, decoration: InputDecoration(labelText: label), obscureText: obscure);
  }
}
