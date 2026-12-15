import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:whippy_bois/splash_screen.dart';
import 'package:whippy_bois/utlis/fcm_bootstrap.dart';
import 'package:whippy_bois/utlis/location_consent_service.dart';
import 'package:whippy_bois/utlis/app_navigation.dart';
import 'package:whippy_bois/utlis/app_theme.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    print('✅ Firebase initialized successfully!');
  } catch (e) {
    print('❌ Firebase initialization error: $e');
  }

  // Initialize the consent service first
  await LocationConsentService().init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Whippy Bois',
      theme: AppTheme.theme,
      // The prominent location disclosure is shown AFTER login (in
      // RoleLoginScreen), before any Android location permission dialog.
      home: const SplashScreen(),
    );
  }
}
