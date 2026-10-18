import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:whippy_bois/splash_screen.dart';
import 'package:whippy_bois/driver_app/driver_tracking_service.dart';
import 'package:whippy_bois/utlis/fcm_bootstrap.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Register background handler + request notification permission
    await FcmBootstrap.ensureInitialized();
    // Register the driver tracking foreground-service handler (does not start
    // the service; the driver dashboard starts it when they go online).
    await DriverTrackingService.init();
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
      title: 'Whippy Bois',
      theme: AppTheme.theme,
      home: const SplashScreen(),
    );
  }
}
