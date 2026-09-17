import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/auth/role_login.dart';

void main() {
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Whippy Bois',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0F1E),
        textTheme: GoogleFonts.poppinsTextTheme(),
      ),
      home: const RoleLoginScreen(initialRole: LoginRole.admin),
    );
  }
}