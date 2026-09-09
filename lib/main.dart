// import 'package:flutter/material.dart';
// import 'package:whippy_bois/auth/login.dart';
// import 'package:whippy_bois/auth/notifications.dart';
// import 'package:whippy_bois/customer_app/cus_main_screen.dart';
// import 'package:whippy_bois/customer_app/event_booking.dart';
// import 'package:whippy_bois/customer_app/home_page.dart';
// import 'package:whippy_bois/driver_app/drive_home.dart';
// import 'package:whippy_bois/driver_app/drive_login.dart';
// import 'package:whippy_bois/driver_app/main_screen.dart';

// void main() {
//   runApp(const MyApp());
// }

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       debugShowCheckedModeBanner: false,
//       title: 'Whippy Bois',
//       theme: ThemeData(
//         colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
//       ),
//       home: const DriverLoginScreen(),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:whippy_bois/auth/login.dart';
import 'package:whippy_bois/auth/notifications.dart';
import 'package:whippy_bois/customer_app/cus_main_screen.dart';
import 'package:whippy_bois/customer_app/event_booking.dart';
import 'package:whippy_bois/customer_app/home_page.dart';
import 'package:whippy_bois/driver_app/drive_home.dart';
import 'package:whippy_bois/driver_app/drive_login.dart';
import 'package:whippy_bois/driver_app/main_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:whippy_bois/web_admin/admin_login.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('✅ Firebase initialized successfully!');
  } catch (e) {
    print('❌ Firebase initialization error: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Whippy Bois admin',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const AdminLoginScreen(),
    );
  }
}