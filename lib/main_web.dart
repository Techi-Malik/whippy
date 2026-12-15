import 'package:flutter/material.dart';
import 'package:whippy_bois/auth/role_login.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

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
      theme: AppTheme.theme,
      home: const RoleLoginScreen(initialRole: LoginRole.admin),
    );
  }
}